-- A blank GST rate on a product is stored as NULL and billed as 0%.
alter table public.products alter column gst_rate drop not null;

create or replace function public.create_counter_invoice(
  p_customer jsonb,
  p_items jsonb,
  p_notes text default '',
  p_initial_payment numeric default 0,
  p_payment_method text default 'cash',
  p_reference text default ''
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_settings public.billing_settings%rowtype;
  v_product public.products%rowtype;
  v_variant public.product_variants%rowtype;
  v_line record;
  v_invoice_id uuid;
  v_sequence bigint;
  v_fy_start integer;
  v_fy text;
  v_invoice_code text;
  v_customer_name text;
  v_customer_state text;
  v_is_intra_state boolean;
  v_quantity integer;
  v_unit_price numeric(12,2);
  v_rate numeric(5,2);
  v_gross numeric(12,2);
  v_taxable numeric(12,2);
  v_tax numeric(12,2);
  v_cgst numeric(12,2);
  v_sgst numeric(12,2);
  v_igst numeric(12,2);
  v_subtotal numeric(12,2) := 0;
  v_cgst_total numeric(12,2) := 0;
  v_sgst_total numeric(12,2) := 0;
  v_igst_total numeric(12,2) := 0;
  v_total numeric(12,2) := 0;
  v_seller_state_code text;
  v_buyer_state_code text;
begin
  if not coalesce((select public.is_admin()), false) then raise exception 'Administrator access is required'; end if;
  if jsonb_typeof(p_customer) <> 'object'
    or length(trim(coalesce(p_customer ->> 'name', ''))) not between 2 and 120
    or (nullif(regexp_replace(coalesce(p_customer ->> 'phone', ''), '\D', '', 'g'), '') is not null
      and length(regexp_replace(coalesce(p_customer ->> 'phone', ''), '\D', '', 'g')) not between 10 and 15)
  then raise exception 'Enter a customer name and a valid phone number, or leave the phone blank'; end if;
  if jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) = 0 or jsonb_array_length(p_items) > 100 then
    raise exception 'A counter invoice must contain between 1 and 100 items';
  end if;
  if coalesce(p_initial_payment, 0) < 0 then raise exception 'Initial payment cannot be negative'; end if;
  if p_payment_method not in ('cash', 'upi', 'bank_transfer', 'card', 'cheque', 'other') then raise exception 'Choose a valid payment method'; end if;

  select * into v_settings from public.billing_settings where id = true;
  if coalesce(v_settings.gst_enabled, false) and nullif(trim(v_settings.business_gstin), '') is null then
    raise exception 'Enter the business GSTIN in Billing settings before enabling GST';
  end if;
  v_customer_name := trim(p_customer ->> 'name');
  v_customer_state := trim(coalesce(p_customer ->> 'state', ''));
  if coalesce(v_settings.gst_enabled, false) then
    if upper(trim(v_settings.business_gstin)) !~ '^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z][1-9A-Z]Z[0-9A-Z]$' then
      raise exception 'Enter a valid 15-character seller GSTIN before issuing a GST invoice';
    end if;
    v_seller_state_code := public.gst_state_code(v_settings.business_state);
    v_buyer_state_code := public.gst_state_code(v_customer_state);
    if v_seller_state_code is null or v_buyer_state_code is null then
      raise exception 'Enter valid seller and customer state names or GST state codes to calculate GST';
    end if;
    if left(upper(trim(v_settings.business_gstin)), 2) <> v_seller_state_code then
      raise exception 'Seller GSTIN state code does not match the business state';
    end if;
    if nullif(trim(p_customer ->> 'gstin'), '') is not null
      and (upper(trim(p_customer ->> 'gstin')) !~ '^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z][1-9A-Z]Z[0-9A-Z]$'
        or left(upper(trim(p_customer ->> 'gstin')), 2) <> v_buyer_state_code) then
      raise exception 'Buyer GSTIN is invalid or its state code does not match the customer state';
    end if;
  end if;
  v_is_intra_state := coalesce(v_seller_state_code = v_buyer_state_code, true);

  v_sequence := nextval('public.billing_invoice_sequence');
  v_fy_start := extract(year from current_date)::integer - case when extract(month from current_date) < 4 then 1 else 0 end;
  v_fy := v_fy_start::text || '-' || right((v_fy_start + 1)::text, 2);
  v_invoice_code := coalesce(nullif(trim(v_settings.invoice_prefix), ''), 'GR') || '/' || v_fy || '/' || lpad(v_sequence::text, 6, '0');

  insert into public.billing_invoices (
    invoice_sequence, invoice_code, order_id, issue_date,
    seller_name, seller_address, seller_city, seller_state, seller_postal_code, seller_gstin,
    buyer_name, buyer_phone, buyer_address, buyer_city, buyer_state, buyer_postal_code, buyer_gstin,
    notes, created_by
  ) values (
    v_sequence, v_invoice_code, null, current_date,
    coalesce(nullif(v_settings.business_name, ''), 'Giriraja'), v_settings.business_address,
    v_settings.business_city, v_settings.business_state, v_settings.business_postal_code,
    case when v_settings.gst_enabled then v_settings.business_gstin else '' end,
    v_customer_name, trim(coalesce(p_customer ->> 'phone', '')), trim(coalesce(p_customer ->> 'address', '')),
    trim(coalesce(p_customer ->> 'city', '')), v_customer_state, trim(coalesce(p_customer ->> 'postal_code', '')),
    trim(coalesce(p_customer ->> 'gstin', '')), left(trim(coalesce(p_notes, '')), 1000), auth.uid()
  ) returning id into v_invoice_id;

  for v_line in select value from jsonb_array_elements(p_items)
  loop
    if coalesce(v_line.value ->> 'quantity', '') !~ '^[1-9][0-9]{0,3}$' then raise exception 'Invalid item quantity'; end if;
    v_quantity := (v_line.value ->> 'quantity')::integer;
    select * into v_product from public.products p
      where p.id = (v_line.value ->> 'product_id')::uuid and p.is_active for update;
    if not found then raise exception 'A selected product is unavailable'; end if;

    if v_product.has_variants then
      if nullif(v_line.value ->> 'variant_id', '') is null then raise exception 'Choose an option for %', v_product.name; end if;
      update public.product_variants pv set stock_quantity = stock_quantity - v_quantity
        where pv.id = (v_line.value ->> 'variant_id')::uuid and pv.product_id = v_product.id
          and pv.is_active and pv.stock_quantity >= v_quantity
        returning pv.* into v_variant;
      if not found then raise exception 'The selected option is unavailable or out of stock'; end if;
      v_unit_price := v_variant.price;
    else
      if nullif(v_line.value ->> 'variant_id', '') is not null then raise exception 'Invalid option for product'; end if;
      update public.products p set stock_quantity = stock_quantity - v_quantity
        where p.id = v_product.id and p.stock_quantity >= v_quantity
        returning p.* into v_product;
      if not found then raise exception 'Product is out of stock'; end if;
      v_unit_price := v_product.price;
    end if;

    v_rate := case when v_settings.gst_enabled then coalesce(v_product.gst_rate, 0) else 0 end;
    v_gross := round(v_unit_price * v_quantity, 2);
    v_taxable := case when v_rate > 0 then round(v_gross / (1 + v_rate / 100), 2) else v_gross end;
    v_tax := v_gross - v_taxable;
    v_cgst := 0; v_sgst := 0; v_igst := 0;
    if v_is_intra_state then
      v_cgst := round(v_tax / 2, 2);
      v_sgst := v_tax - v_cgst;
    else
      v_igst := v_tax;
    end if;
    insert into public.billing_invoice_items (
      invoice_id, product_id, product_name, variant_name, sku, hsn_sac,
      quantity, unit_price, gst_rate, taxable_value, cgst, sgst, igst, line_total
    ) values (
      v_invoice_id, v_product.id, v_product.name, case when v_product.has_variants then v_variant.name else '' end,
      coalesce(case when v_product.has_variants then v_variant.sku else v_product.sku end, ''), v_product.hsn_sac,
      v_quantity, v_unit_price, v_rate, v_taxable, v_cgst, v_sgst, v_igst, v_gross
    );
    v_subtotal := v_subtotal + v_taxable;
    v_total := v_total + v_gross;
    v_cgst_total := v_cgst_total + v_cgst;
    v_sgst_total := v_sgst_total + v_sgst;
    v_igst_total := v_igst_total + v_igst;
    v_variant := null;
  end loop;

  update public.billing_invoices set subtotal = v_subtotal, cgst_total = v_cgst_total,
    sgst_total = v_sgst_total, igst_total = v_igst_total, total = v_total
  where id = v_invoice_id;
  if coalesce(p_initial_payment, 0) > v_total then raise exception 'Initial payment cannot exceed the invoice total'; end if;
  if coalesce(p_initial_payment, 0) > 0 then
    perform public.record_invoice_payment(v_invoice_id, p_initial_payment, p_payment_method, p_reference);
  end if;
  return v_invoice_id;
end;
$$;

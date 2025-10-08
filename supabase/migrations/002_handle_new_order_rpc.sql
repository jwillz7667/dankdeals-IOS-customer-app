-- supabase/migrations/002_handle_new_order_rpc.sql

-- This function handles the creation of a new order and its associated items
-- in a single transaction to ensure data integrity.
create or replace function public.handle_new_order(
    user_id_input uuid,
    dispensary_id_input uuid,
    delivery_address_id_input uuid,
    payment_method_id_input uuid,
    order_items_input jsonb,
    delivery_fee_input real,
    tax_input real
)
returns jsonb
language plpgsql
as $$
declare
    new_order_id uuid;
    new_order_jsonb jsonb;
    item record;
    calculated_subtotal real := 0;
    calculated_total real;
begin
    -- Calculate subtotal from input items
    for item in select * from jsonb_to_recordset(order_items_input) as x(quantity int, price real)
    loop
        calculated_subtotal := calculated_subtotal + (item.quantity * item.price);
    end loop;

    calculated_total := calculated_subtotal + delivery_fee_input + tax_input;

    -- Insert into the orders table and get the new order's ID
    insert into public.orders (
        user_id,
        dispensary_id,
        delivery_address_id,
        payment_method_id,
        subtotal,
        delivery_fee,
        tax,
        total,
        status,
        estimated_delivery
    ) values (
        user_id_input,
        dispensary_id_input,
        delivery_address_id_input,
        payment_method_id_input,
        calculated_subtotal,
        delivery_fee_input,
        tax_input,
        calculated_total,
        'confirmed',
        now() + interval '45 minutes'
    ) returning id into new_order_id;

    -- Insert into the order_items table
    for item in select * from jsonb_to_recordset(order_items_input) as x(product_id uuid, variant_id uuid, product_name text, product_image text, variant_size text, quantity int, price real)
    loop
        insert into public.order_items (
            order_id,
            product_id,
            variant_id,
            product_name,
            product_image,
            variant_size,
            quantity,
            price,
            total
        ) values (
            new_order_id,
            item.product_id,
            item.variant_id,
            item.product_name,
            item.product_image,
            item.variant_size,
            item.quantity,
            item.price,
            (item.quantity * item.price)
        );
    end loop;

    -- Fetch the newly created order with its items to return
    select to_jsonb(o) into new_order_jsonb
    from (
        select
            *,
            (
                select jsonb_agg(oi)
                from public.order_items oi
                where oi.order_id = new_order_id
            ) as items
        from public.orders
        where id = new_order_id
    ) o;

    return new_order_jsonb;
end;
$$;
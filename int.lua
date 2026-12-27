local storage = core.get_mod_storage()
local STARTING_MONEY = 100000000000000 -- 100 Trillion

-- Format huge numbers with commas (e.g., $100,000,000,000,000)
local function format_money(amount)
    local formatted = string.format("%.0f", amount)
    while true do
        local k
        formatted, k = string.gsub(formatted, "^(-?%d+)(%d%d%d)", "%1,%2")
        if k == 0 then break end
    end
    return "$" .. formatted
end

-- Get or save player balance
local function get_money(name)
    return tonumber(storage:get_string("bal_" .. name)) or 0
end

local function set_money(name, amount)
    storage:set_string("bal_" .. name, string.format("%.0f", amount))
end

-- Give 100 Trillion the first time you join
core.register_on_joinplayer(function(player)
    local name = player:get_player_name()
    if storage:get_string("init_" .. name) ~= "true" then
        set_money(name, STARTING_MONEY)
        storage:set_string("init_" .. name, "true")
        core.chat_send_player(name, "Welcome! You received " .. format_money(STARTING_MONEY) .. ". Type /shop to spend it!")
    end
end)

-- Shop Catalog (Valid Mineclonia Item IDs + Realistic Prices)
local shop_items = {
    { id = "mcl_core:apple_gold",           name = "Golden Apple",           amount = 1,  price = 250 },
    { id = "mcl_core:apple_gold_enchanted", name = "Enchanted Golden Apple", amount = 1,  price = 5000 },
    { id = "mcl_core:diamond",              name = "Diamond (x8)",           amount = 8,  price = 800 },
    { id = "mcl_core:iron_ingot",           name = "Iron Ingot (x16)",       amount = 16, price = 160 },
    { id = "mcl_core:gold_ingot",           name = "Gold Ingot (x16)",       amount = 16, price = 320 },
    { id = "mcl_core:obsidian",             name = "Obsidian (x14)",         amount = 14, price = 420 },
    { id = "mcl_core:emerald",              name = "Emerald (x8)",           amount = 8,  price = 600 },
    { id = "mcl_core:cobble",               name = "Cobblestone (x64)",      amount = 64, price = 32 },
}

-- Build the Shop GUI
local function show_shop(name)
    local bal = get_money(name)
    local formspec = {
        "formspec_version[4]",
        "size[10.5,9.5]",
        "label[0.5,0.6;Mineclonia Item Shop]",
        "label[0.5,1.1;Your Balance: " .. format_money(bal) .. "]",
    }

    local y = 1.8
    for i, item in ipairs(shop_items) do
        table.insert(formspec, string.format("item_image[0.5,%f;0.8,0.8;%s]", y - 0.15, item.id))
        table.insert(formspec, string.format("label[1.5,%f;%s]", y + 0.25, item.name))
        table.insert(formspec, string.format("label[5.5,%f;%s]", y + 0.25, format_money(item.price)))
        table.insert(formspec, string.format("button[8.0,%f;2.0,0.7;buy_%d;Buy]", y - 0.1, i))
        y = y + 0.9
    end

    core.show_formspec(name, "rich_shop:main", table.concat(formspec, ""))
end

-- Handle Buy Button Clicks
core.register_on_player_receive_fields(function(player, formname, fields)
    if formname ~= "rich_shop:main" then return end
    local name = player:get_player_name()

    for i, item in ipairs(shop_items) do
        if fields["buy_" .. i] then
            local bal = get_money(name)
            local inv = player:get_inventory()
            local stack = ItemStack(item.id .. " " .. item.amount)

            if bal < item.price then
                core.chat_send_player(name, "Not enough money!")
            elseif not inv:room_for_item("main", stack) then
                core.chat_send_player(name, "Your inventory is full!")
            else
                set_money(name, bal - item.price)
                inv:add_item("main", stack)
                core.chat_send_player(name, "Bought " .. item.name .. " for " .. format_money(item.price) .. "!")
                show_shop(name)
            end
            return
        end
    end
end)

-- Chat Commands: /shop and /money
core.register_chatcommand("shop", {
    description = "Open the item shop",
    func = function(name)
        show_shop(name)
        return true
    end,
})

core.register_chatcommand("money", {
    description = "Check your current balance",
    func = function(name)
        return true, "Balance: " .. format_money(get_money(name))
    end,
})

--!strict
-- Authored conversation engine. Hidden order details are revealed only when asked.

local function load(robloxGetter: () -> any, lunePath: string): any
	local ok, moduleScript = pcall(function()
		return script
	end)
	if ok and moduleScript ~= nil then
		return robloxGetter()
	end
	return require(lunePath)
end

local RecipeDatabase = load(function()
	return require(script.Parent.Parent.Config.RecipeDatabase)
end, "../Config/RecipeDatabase")
local IngredientDatabase = load(function()
	return require(script.Parent.Parent.Config.IngredientDatabase)
end, "../Config/IngredientDatabase")

export type Session = {
	order: any,
	personality: string,
	revealed: { [string]: boolean },
	transcript: { { speaker: string, text: string } },
	askedBrand: boolean,
	finishedTalking: boolean,
	patience: number,
}

local DialogueEngine = {}

local function say(session: Session, speaker: string, text: string)
	table.insert(session.transcript, { speaker = speaker, text = text })
end

local function productName(id: string?): string
	if id == nil then
		return "no cheese"
	end
	local product = IngredientDatabase.get(id)
	if product then
		return product.name
	end
	return id
end

local function listNames(ids: { string }): string
	if #ids == 0 then
		return "nothing else"
	end
	local names = {}
	for _, id in ids do
		table.insert(names, productName(id))
	end
	if #names == 1 then
		return names[1]
	end
	local last = table.remove(names)
	return table.concat(names, ", ") .. " and " .. last
end

function DialogueEngine.new(order: any, personality: string, patience: number): Session
	return {
		order = order,
		personality = personality,
		revealed = {},
		transcript = {},
		askedBrand = false,
		finishedTalking = false,
		patience = patience,
	}
end

function DialogueEngine.needsBrandQuestion(session: Session): boolean
	return session.order.brand ~= nil and not session.revealed.brand
end

local function impatientPrefix(session: Session): string
	if session.personality == "impatient" then
		return "Yeah, "
	end
	if session.personality == "quiet" then
		return ""
	end
	return ""
end

function DialogueEngine.ask(session: Session, questionId: string): string
	local order = session.order
	local reply = "I'm not sure what you mean."

	if questionId == "greet" or questionId == "start" then
		session.revealed.greet = true
		local recipe = RecipeDatabase.get(order.recipeId)
		local title = if recipe then recipe.name else "a sandwich"
		if session.personality == "unfamiliar" then
			reply = "Hi. I think I want a turkey sub, if that's alright."
		elseif session.personality == "family" then
			reply = "Can I get a couple sandwiches? Let's start with " .. title .. "."
		else
			reply = "Can I get " .. title .. "?"
		end
		session.revealed.recipe = true
	elseif questionId == "brand" then
		session.askedBrand = true
		session.revealed.brand = true
		if session.personality == "budget" then
			reply = "Whichever one's cheaper. The regular Buplix is fine."
			order.brand = "Buplix"
		elseif session.personality == "unfamiliar" then
			reply = "What's the difference?"
			session.revealed.brand = false
		else
			reply = "Let's do " .. order.brand .. "."
		end
	elseif questionId == "brand_difference" then
		reply = "Boar's Crown is our premium deli meat. Buplix is our regular store brand."
		-- Employee explanation; customer has not chosen yet.
		say(session, "Employee", reply)
		return reply
	elseif questionId == "size" then
		if DialogueEngine.needsBrandQuestion(session) then
			reply = "Before that, is this the regular meat or the premium one?"
		else
			session.revealed.size = true
			reply = order.size .. ", please."
		end
	elseif questionId == "bread" then
		session.revealed.bread = true
		reply = productName(order.breadId) .. "."
	elseif questionId == "turkey" or questionId == "ham" or questionId == "meat" then
		session.revealed.meat = true
		reply = "The " .. listNames(order.meatIds) .. "."
	elseif questionId == "cheese" then
		session.revealed.cheese = true
		if order.cheeseId == nil then
			reply = "No cheese."
		else
			reply = productName(order.cheeseId) .. "."
		end
	elseif questionId == "toast" then
		session.revealed.toast = true
		reply = if order.toasted then "Yes, just the meat and cheese." else "No, leave it cold."
	elseif questionId == "condiments" then
		session.revealed.condiments = true
		reply = if #order.condiments == 0 then "No condiments." else listNames(order.condiments) .. "."
	elseif questionId == "toppings" then
		session.revealed.toppings = true
		reply = listNames(order.toppings) .. "."
	elseif questionId == "anything_else" then
		session.revealed.anythingElse = true
		local extras = {}
		if #order.condiments > 0 and not session.revealed.condiments then
			table.insert(extras, listNames(order.condiments))
			session.revealed.condiments = true
		end
		if order.toasted and not session.revealed.toast then
			table.insert(extras, "please toast it")
			session.revealed.toast = true
		end
		reply = if #extras == 0 then "That's everything." else table.concat(extras, ", and ") .. "."
	elseif questionId == "oil_vinegar" then
		session.revealed.oil = true
		local wants = false
		for _, id in order.condiments do
			if id == "olive_oil" or id == "red_wine_vinegar" or id == "sub_dressing" then
				wants = true
			end
		end
		reply = if wants then "Yes, a little oil and vinegar." else "No, thank you."
	elseif questionId == "seasoning" then
		session.revealed.seasoning = true
		reply = "Just salt and pepper is fine."
	elseif questionId == "cut" then
		session.revealed.cut = true
		if order.cut == "Quarter" then
			reply = "Actually, can you cut it into four pieces?"
		elseif order.cut == "None" then
			reply = "Please don't cut it."
		else
			reply = "Yes, cut it in half."
		end
	elseif questionId == "side" then
		reply = "No side today."
	elseif questionId == "repeat" then
		reply = DialogueEngine.summary(session)
	elseif questionId == "confirm" then
		session.finishedTalking = true
		reply = "Yes, that's right."
	elseif questionId == "recommend" then
		reply = "Whatever you think tastes good. Turkey is fine."
	end

	reply = impatientPrefix(session) .. reply
	say(session, "Customer", reply)
	return reply
end

function DialogueEngine.summary(session: Session): string
	local bits = {}
	local order = session.order
	if session.revealed.recipe then
		local recipe = RecipeDatabase.get(order.recipeId)
		table.insert(bits, if recipe then recipe.name else "sandwich")
	end
	if session.revealed.brand then
		table.insert(bits, order.brand)
	end
	if session.revealed.size then
		table.insert(bits, order.size)
	end
	if session.revealed.bread then
		table.insert(bits, productName(order.breadId))
	end
	if session.revealed.meat then
		table.insert(bits, listNames(order.meatIds))
	end
	if session.revealed.cheese then
		table.insert(bits, productName(order.cheeseId))
	end
	if session.revealed.toppings then
		table.insert(bits, listNames(order.toppings))
	end
	if #bits == 0 then
		return "I haven't really said yet."
	end
	return "I asked for " .. table.concat(bits, ", ") .. "."
end

function DialogueEngine.publicNotes(session: Session, difficulty: string): { string }
	if difficulty == "Realistic" then
		return {}
	end
	local notes = {}
	if difficulty == "Training" then
		table.insert(notes, DialogueEngine.summary(session))
		return notes
	end
	-- Standard: only revealed facts.
	if session.revealed.brand then
		table.insert(notes, "Brand: " .. session.order.brand)
	end
	if session.revealed.size then
		table.insert(notes, "Size: " .. session.order.size)
	end
	if session.revealed.bread then
		table.insert(notes, "Bread: " .. productName(session.order.breadId))
	end
	if session.revealed.meat then
		table.insert(notes, "Meat: " .. listNames(session.order.meatIds))
	end
	if session.revealed.cheese then
		table.insert(notes, "Cheese: " .. productName(session.order.cheeseId))
	end
	if session.revealed.toppings then
		table.insert(notes, "Toppings: " .. listNames(session.order.toppings))
	end
	if session.revealed.condiments then
		table.insert(notes, "Condiments: " .. listNames(session.order.condiments))
	end
	if session.revealed.toast then
		table.insert(notes, if session.order.toasted then "Toasted" else "Not toasted")
	end
	if session.revealed.cut then
		table.insert(notes, "Cut: " .. session.order.cut)
	end
	return notes
end

DialogueEngine.Questions = {
	{ id = "greet", text = "Hey, what can I get started for you?" },
	{ id = "brand", text = "Will that be Buplix or Boar's Crown?" },
	{ id = "brand_difference", text = "Boar's Crown is our premium meat. Buplix is our store brand." },
	{ id = "size", text = "Would you like a whole or a half?" },
	{ id = "bread", text = "What kind of bread would you like?" },
	{ id = "meat", text = "Which meat would you like?" },
	{ id = "cheese", text = "What kind of cheese?" },
	{ id = "toast", text = "Would you like that toasted?" },
	{ id = "toppings", text = "What toppings would you like?" },
	{ id = "condiments", text = "Would you like mayonnaise or mustard?" },
	{ id = "anything_else", text = "Would you like anything else on that?" },
	{ id = "oil_vinegar", text = "Would you like oil and vinegar?" },
	{ id = "seasoning", text = "Salt, pepper, or oregano?" },
	{ id = "cut", text = "Would you like that cut?" },
	{ id = "side", text = "Would you like anything on the side?" },
	{ id = "repeat", text = "Could you repeat that?" },
	{ id = "confirm", text = "Did I get everything correct?" },
}

return DialogueEngine

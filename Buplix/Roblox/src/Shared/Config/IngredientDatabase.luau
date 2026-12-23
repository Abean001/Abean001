--!strict
-- Configurable ingredient catalog.
-- Display names are original Buplix / Boar's Crown names.
-- "reference" notes the public product category used during research.
-- Prices are fictional gameplay values, not store prices.

export type Product = {
	id: string,
	name: string,
	brand: string,
	category: string,
	family: string,
	plu: number,
	pricePerLb: number?,
	unitPrice: number?,
	sliceKind: string?,
	reference: string,
	color: { number },
}

local products: { Product } = {}

local function add(product: Product)
	table.insert(products, product)
end

-- Standard Buplix meats
local standardMeats = {
	{ "oven_roasted_turkey", "Oven-Roasted Turkey", "turkey", 7.49, "Publix-style oven-roasted turkey breast category" },
	{ "smoked_turkey", "Smoked Turkey", "turkey", 7.49, "common supermarket smoked turkey category" },
	{ "honey_turkey", "Honey Turkey", "turkey", 7.69, "common supermarket honey turkey category" },
	{ "tavern_ham", "Tavern Ham", "ham", 6.99, "Publix Tavern Ham product page category" },
	{ "honey_ham", "Honey Ham", "ham", 6.99, "common supermarket honey ham category" },
	{ "black_forest_ham", "Black Forest Ham", "ham", 7.29, "common deli Black Forest ham category" },
	{ "roast_beef", "Roast Beef", "beef", 8.49, "Publix Ultimate sub lists top round roast beef" },
	{ "genoa_salami", "Genoa Salami", "italian", 7.99, "Publix Italian sub lists Genoa salami" },
	{ "hard_salami", "Hard Salami", "italian", 7.99, "common deli hard salami category" },
	{ "bologna", "Bologna", "other", 5.49, "Publix delivery American sub lists bologna" },
	{ "pepperoni", "Pepperoni", "italian", 7.49, "common deli pepperoni category" },
	{ "chicken_breast", "Chicken Breast", "chicken", 7.79, "common deli chicken breast category" },
	{ "corned_beef", "Corned Beef", "beef", 8.99, "common deli corned beef category" },
	{ "pastrami", "Pastrami", "beef", 8.99, "common deli pastrami category" },
	{ "capicola", "Capicola", "italian", 8.49, "Publix Italian sub lists capicola" },
}

local plu = 1101
for _, row in standardMeats do
	add({
		id = "buplix_" .. row[1],
		name = row[2],
		brand = "Buplix",
		category = "meat",
		family = row[3],
		plu = plu,
		pricePerLb = row[4],
		sliceKind = "Meat",
		reference = row[5],
		color = { 196, 142, 122 },
	})
	plu += 1
end

local premiumMeats = {
	{ "golden_oven_turkey", "Golden Oven Turkey", "turkey", 10.99, "Boar's Head Ovengold roasted turkey breast, public product page" },
	{ "honey_maple_turkey", "Honey Maple Turkey", "turkey", 10.99, "premium honey turkey category" },
	{ "smoked_turkey", "Smoked Turkey", "turkey", 10.79, "premium smoked turkey category" },
	{ "cajun_turkey", "Cajun Turkey", "turkey", 11.29, "seasoned premium turkey category" },
	{ "cracked_pepper_turkey", "Cracked Pepper Turkey", "turkey", 11.29, "seasoned premium turkey category" },
	{ "mesquite_turkey", "Mesquite Turkey", "turkey", 11.29, "seasoned premium turkey category" },
	{ "low_sodium_turkey", "Low Sodium Turkey", "turkey", 10.79, "lower-sodium turkey category" },
	{ "herb_roasted_turkey", "Herb Roasted Turkey", "turkey", 11.19, "herb-seasoned turkey category" },
	{ "tavern_ham", "Tavern Ham", "ham", 10.49, "premium tavern ham category" },
	{ "black_forest_ham", "Black Forest Ham", "ham", 10.49, "premium Black Forest ham category" },
	{ "honey_maple_ham", "Honey Maple Ham", "ham", 10.69, "premium honey ham category" },
	{ "deluxe_ham", "Deluxe Ham", "ham", 10.29, "premium cooked ham category" },
	{ "virginia_ham", "Virginia Ham", "ham", 11.49, "country ham category" },
	{ "smoked_ham", "Smoked Ham", "ham", 10.59, "smoked ham category" },
	{ "london_broil", "London Broil Roast Beef", "beef", 12.49, "Boar's Head London Broil top round roast beef, public product page" },
	{ "top_round_roast_beef", "Top Round Roast Beef", "beef", 11.99, "Publix Ultimate and Boar's Head roast beef subs reference top round" },
	{ "seasoned_roast_beef", "Seasoned Roast Beef", "beef", 12.19, "seasoned roast beef category" },
	{ "corned_beef", "Corned Beef", "beef", 12.29, "premium corned beef category" },
	{ "pastrami", "Pastrami", "beef", 12.29, "premium pastrami category" },
	{ "rotisserie_chicken", "Rotisserie Chicken", "chicken", 10.99, "rotisserie chicken breast category" },
	{ "buffalo_chicken", "Buffalo Chicken", "chicken", 11.29, "seasoned chicken category" },
	{ "roasted_chicken", "Roasted Chicken", "chicken", 10.99, "roasted chicken breast category" },
	{ "honey_chicken", "Honey Chicken", "chicken", 11.19, "honey chicken category" },
	{ "spicy_chicken", "Spicy Chicken", "chicken", 11.29, "spicy chicken category" },
	{ "genoa_salami", "Genoa Salami", "italian", 11.49, "premium Genoa salami category" },
	{ "hard_salami", "Hard Salami", "italian", 11.49, "premium hard salami category" },
	{ "capicola", "Capicola", "italian", 11.79, "premium capicola category" },
	{ "pepperoni", "Pepperoni", "italian", 10.99, "premium pepperoni category" },
	{ "mortadella", "Mortadella", "italian", 11.29, "mortadella category" },
	{ "prosciutto", "Prosciutto", "italian", 14.99, "prosciutto category" },
	{ "soppressata", "Sopressata", "italian", 12.49, "soppressata category" },
	{ "bologna", "Bologna", "other", 8.49, "premium bologna category" },
	{ "beef_bologna", "Beef Bologna", "other", 8.79, "beef bologna category" },
}

plu = 2101
for _, row in premiumMeats do
	add({
		id = "crown_" .. row[1],
		name = row[2],
		brand = "Boar's Crown",
		category = "meat",
		family = row[3],
		plu = plu,
		pricePerLb = row[4],
		sliceKind = "Meat",
		reference = row[5],
		color = { 168, 92, 78 },
	})
	plu += 1
end

local cheeses = {
	{ "white_american", "White American", "Buplix", 5.99, "Publix delivery cheese list includes White American" },
	{ "yellow_american", "Yellow American", "Buplix", 5.99, "Publix delivery cheese list includes Yellow American" },
	{ "provolone", "Provolone", "Buplix", 6.49, "Publix Italian and Ultimate subs list provolone" },
	{ "picante_provolone", "Picante Provolone", "Boar's Crown", 8.49, "seasoned provolone category" },
	{ "swiss", "Swiss", "Buplix", 6.79, "Publix delivery cheese list includes Swiss" },
	{ "baby_swiss", "Baby Swiss", "Boar's Crown", 8.79, "baby Swiss category" },
	{ "muenster", "Muenster", "Buplix", 6.49, "Publix delivery cheese list includes Muenster" },
	{ "mild_cheddar", "Mild Cheddar", "Buplix", 6.29, "Publix delivery cheese list includes Cheddar" },
	{ "sharp_cheddar", "Sharp Cheddar", "Boar's Crown", 8.29, "sharp cheddar category" },
	{ "extra_sharp_cheddar", "Extra Sharp Cheddar", "Boar's Crown", 8.59, "extra sharp cheddar category" },
	{ "white_cheddar", "White Cheddar", "Boar's Crown", 8.39, "white cheddar category" },
	{ "irish_cheddar", "Irish Cheddar", "Boar's Crown", 9.19, "Irish cheddar category" },
	{ "pepper_jack", "Pepper Jack", "Buplix", 6.59, "pepper jack category" },
	{ "monterey_jack", "Monterey Jack", "Buplix", 6.39, "Monterey Jack category" },
	{ "colby_jack", "Colby Jack", "Buplix", 6.39, "Colby Jack category" },
	{ "mozzarella", "Mozzarella", "Buplix", 6.19, "mozzarella category" },
	{ "gouda", "Gouda", "Boar's Crown", 8.99, "Gouda category" },
	{ "smoked_gouda", "Smoked Gouda", "Boar's Crown", 9.29, "smoked Gouda category" },
	{ "havarti", "Havarti", "Boar's Crown", 8.89, "Havarti category" },
	{ "horseradish_cheddar", "Horseradish Cheddar", "Boar's Crown", 8.79, "horseradish cheddar category" },
	{ "vegan_cheese", "Garden Slice", "Buplix", 7.49, "Publix veggie sub page mentions Chao vegan cheese as a dairy-free option; in-game name is fictional" },
}

plu = 3101
for _, row in cheeses do
	add({
		id = row[1],
		name = row[2],
		brand = row[3],
		category = "cheese",
		family = "cheese",
		plu = plu,
		pricePerLb = row[4],
		sliceKind = "Cheese",
		reference = row[5],
		color = { 236, 214, 140 },
	})
	plu += 1
end

local breads = {
	{ "white", "White", "Golden crust with a pale, soft interior." },
	{ "soft_sub_roll", "Soft Sub Roll", "Softer roll with a lighter browned surface. Fictional Buplix variety specified for this experience." },
	{ "wheat", "Wheat", "Brown exterior and wheat-colored crumb." },
	{ "five_grain", "Five Grain", "Darker crust with visible seeds." },
}

for _, row in breads do
	add({
		id = row[1],
		name = row[2],
		brand = "Buplix",
		category = "bread",
		family = "bread",
		plu = 0,
		unitPrice = 0,
		reference = row[3],
		color = { 214, 168, 104 },
	})
end

local toppings = {
	"shredded_lettuce",
	"spinach",
	"tomato",
	"white_onion",
	"red_onion",
	"green_pepper",
	"banana_peppers",
	"jalapenos",
	"pickles",
	"black_olives",
	"cucumbers",
	"mushrooms",
	"avocado",
	"bacon",
	"roasted_red_peppers",
}

local toppingNames = {
	shredded_lettuce = "Shredded Lettuce",
	spinach = "Spinach",
	tomato = "Tomato",
	white_onion = "White Onion",
	red_onion = "Red Onion",
	green_pepper = "Green Bell Pepper",
	banana_peppers = "Banana Peppers",
	jalapenos = "Jalapeños",
	pickles = "Pickles",
	black_olives = "Black Olives",
	cucumbers = "Cucumbers",
	mushrooms = "Mushrooms",
	avocado = "Avocado",
	bacon = "Bacon",
	roasted_red_peppers = "Roasted Red Peppers",
}

for _, id in toppings do
	add({
		id = id,
		name = toppingNames[id],
		brand = "Buplix",
		category = "topping",
		family = "topping",
		plu = 0,
		reference = "Publix sub topping lists include lettuce, tomato, onion, peppers, pickles, olives, spinach, and cucumber; mushrooms, bacon, and avocado are included from the project menu.",
		color = { 120, 160, 80 },
	})
end

local condiments = {
	{ "mayonnaise", "Mayonnaise" },
	{ "light_mayonnaise", "Light Mayonnaise" },
	{ "yellow_mustard", "Yellow Mustard" },
	{ "spicy_mustard", "Spicy Mustard" },
	{ "honey_mustard", "Honey Mustard" },
	{ "dijon_mustard", "Dijon Mustard" },
	{ "ranch", "Ranch" },
	{ "chipotle_mayonnaise", "Chipotle Mayonnaise" },
	{ "garlic_aioli", "Garlic Aioli" },
	{ "buffalo_sauce", "Buffalo Sauce" },
	{ "barbecue_sauce", "Barbecue Sauce" },
	{ "sweet_onion_sauce", "Sweet Onion Sauce" },
	{ "sub_dressing", "Sub Dressing" },
	{ "olive_oil", "Olive Oil" },
	{ "red_wine_vinegar", "Red Wine Vinegar" },
	{ "salt", "Salt" },
	{ "black_pepper", "Black Pepper" },
	{ "oregano", "Oregano" },
}

for _, row in condiments do
	add({
		id = row[1],
		name = row[2],
		brand = "Buplix",
		category = "condiment",
		family = "condiment",
		plu = 0,
		reference = "Publix delivery pages list mayonnaise, yellow mustard, spicy mustard, honey mustard, oil, vinegar, salt, pepper, and oregano. Other sauces are project-specified fictional stock.",
		color = { 230, 220, 180 },
	})
end

local byId: { [string]: Product } = {}
local byPlu: { [number]: Product } = {}
for _, product in products do
	byId[product.id] = product
	if product.plu > 0 then
		byPlu[product.plu] = product
	end
end

local IngredientDatabase = {}

function IngredientDatabase.all(): { Product }
	return products
end

function IngredientDatabase.get(id: string): Product?
	return byId[id]
end

function IngredientDatabase.byPlu(pluNumber: number): Product?
	return byPlu[pluNumber]
end

function IngredientDatabase.list(category: string, brand: string?): { Product }
	local result = {}
	for _, product in products do
		if product.category == category and (brand == nil or product.brand == brand) then
			table.insert(result, product)
		end
	end
	return result
end

function IngredientDatabase.breads(): { Product }
	return IngredientDatabase.list("bread")
end

return IngredientDatabase

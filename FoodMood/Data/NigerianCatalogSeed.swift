import Foundation

/// Curated offline Nigerian food catalog using local market units.
/// IMPORTANT: Every `unitPriceNaira` starts as `nil` (unpriced) so the app never invents fake market prices.
enum NigerianCatalogSeed {

    static let ingredients: [Ingredient] = [
        // MARK: Grains & Staples
        Ingredient(id: "rice", name: "Parboiled Rice", category: .grainsAndStaples, marketUnit: .derica),
        Ingredient(id: "beans", name: "Beans", category: .grainsAndStaples, marketUnit: .derica),
        Ingredient(id: "garri", name: "Garri (Ijebu / Yellow)", category: .grainsAndStaples, marketUnit: .derica),
        Ingredient(id: "yam_flour", name: "Yam Flour (Elubo / Amala)", category: .grainsAndStaples, marketUnit: .congo),
        Ingredient(id: "semo", name: "Semovita / Wheat", category: .grainsAndStaples, marketUnit: .kg),
        Ingredient(id: "poundo_yam", name: "Poundo Yam Flour", category: .grainsAndStaples, marketUnit: .pack),
        Ingredient(id: "spaghetti", name: "Spaghetti", category: .grainsAndStaples, marketUnit: .pack),
        Ingredient(id: "noodles", name: "Instant Noodles", category: .grainsAndStaples, marketUnit: .pack),
        Ingredient(id: "pap_ogi", name: "Ogi / Pap Paste", category: .grainsAndStaples, marketUnit: .wrap),
        Ingredient(id: "oats", name: "Rolled Oats", category: .grainsAndStaples, marketUnit: .tin),
        Ingredient(id: "flour", name: "All-Purpose Flour", category: .grainsAndStaples, marketUnit: .kg),
        Ingredient(id: "egusi", name: "Ground Egusi (Melon)", category: .grainsAndStaples, marketUnit: .cup),
        Ingredient(id: "ogbono", name: "Ground Ogbono", category: .grainsAndStaples, marketUnit: .cup),
        Ingredient(id: "cornflakes", name: "Cornflakes Cereal", category: .grainsAndStaples, marketUnit: .pack),

        // MARK: Tubers & Plantain
        Ingredient(id: "plantain", name: "Ripe Plantain", category: .tubersAndPlantain, marketUnit: .bunch),
        Ingredient(id: "yam", name: "Yam", category: .tubersAndPlantain, marketUnit: .tuber),
        Ingredient(id: "sweet_potato", name: "Sweet Potato", category: .tubersAndPlantain, marketUnit: .kg),
        Ingredient(id: "irish_potato", name: "Irish Potato", category: .tubersAndPlantain, marketUnit: .kg),

        // MARK: Proteins
        Ingredient(id: "eggs", name: "Eggs", category: .proteins, marketUnit: .crate),
        Ingredient(id: "titus_fish", name: "Titus / Mackerel Fish", category: .proteins, marketUnit: .piece),
        Ingredient(id: "dried_fish", name: "Dried / Smoked Fish", category: .proteins, marketUnit: .piece),
        Ingredient(id: "crayfish", name: "Ground Crayfish", category: .proteins, marketUnit: .cup),
        Ingredient(id: "ponmo", name: "Ponmo (Cow Skin)", category: .proteins, marketUnit: .wrap),
        Ingredient(id: "beef", name: "Beef", category: .proteins, marketUnit: .kg),
        Ingredient(id: "chicken", name: "Chicken", category: .proteins, marketUnit: .kg),
        Ingredient(id: "sardine", name: "Canned Sardines", category: .proteins, marketUnit: .tin),
        Ingredient(id: "baked_beans", name: "Baked Beans", category: .proteins, marketUnit: .tin),
        Ingredient(id: "groundnut", name: "Roasted Groundnuts", category: .proteins, marketUnit: .cup),

        // MARK: Oils & Seasonings
        Ingredient(id: "palm_oil", name: "Palm Oil", category: .oilsAndSeasonings, marketUnit: .bottle),
        Ingredient(id: "groundnut_oil", name: "Vegetable / Groundnut Oil", category: .oilsAndSeasonings, marketUnit: .bottle),
        Ingredient(id: "maggi", name: "Seasoning Cubes (Maggi / Knorr)", category: .oilsAndSeasonings, marketUnit: .pack),
        Ingredient(id: "salt", name: "Salt", category: .oilsAndSeasonings, marketUnit: .pack),
        Ingredient(id: "curry", name: "Curry Powder", category: .oilsAndSeasonings, marketUnit: .sachet),
        Ingredient(id: "thyme", name: "Dried Thyme", category: .oilsAndSeasonings, marketUnit: .sachet),
        Ingredient(id: "tomato_paste", name: "Tomato Paste", category: .oilsAndSeasonings, marketUnit: .sachet),
        Ingredient(id: "iru", name: "Iru (Locust Beans)", category: .oilsAndSeasonings, marketUnit: .wrap),
        Ingredient(id: "pepper_soup_spice", name: "Pepper Soup Spice", category: .oilsAndSeasonings, marketUnit: .sachet),
        Ingredient(id: "dry_pepper", name: "Dry Ground Pepper", category: .oilsAndSeasonings, marketUnit: .sachet),
        Ingredient(id: "butter", name: "Butter / Margarine", category: .oilsAndSeasonings, marketUnit: .pack),

        // MARK: Fresh Produce & Pepper Mix
        Ingredient(id: "tomatoes", name: "Fresh Tomatoes", category: .freshProduce, marketUnit: .wrap),
        Ingredient(id: "tatashe", name: "Tatashe (Red Bell Pepper)", category: .freshProduce, marketUnit: .wrap),
        Ingredient(id: "ata_rodo", name: "Ata Rodo (Scotch Bonnet)", category: .freshProduce, marketUnit: .wrap),
        Ingredient(id: "onions", name: "Onions", category: .freshProduce, marketUnit: .wrap),
        Ingredient(id: "ewedu_leaf", name: "Ewedu Leaves", category: .freshProduce, marketUnit: .bunch),
        Ingredient(id: "efo_leaf", name: "Efo / Spinach / Ugu", category: .freshProduce, marketUnit: .bunch),
        Ingredient(id: "okra", name: "Fresh Okra", category: .freshProduce, marketUnit: .wrap),
        Ingredient(id: "carrot", name: "Carrots", category: .freshProduce, marketUnit: .wrap),
        Ingredient(id: "green_peas", name: "Green Peas / Sweetcorn", category: .freshProduce, marketUnit: .tin),
        Ingredient(id: "green_pepper", name: "Green Bell Pepper", category: .freshProduce, marketUnit: .piece),
        Ingredient(id: "ginger_garlic", name: "Ginger & Garlic", category: .freshProduce, marketUnit: .wrap),
        Ingredient(id: "banana", name: "Bananas", category: .freshProduce, marketUnit: .bunch),
        Ingredient(id: "coconut", name: "Coconut", category: .freshProduce, marketUnit: .piece),

        // MARK: Dairy & Breakfast
        Ingredient(id: "bread", name: "Sliced Bread", category: .dairyAndBreakfast, marketUnit: .loaf),
        Ingredient(id: "milk", name: "Powdered / Liquid Milk", category: .dairyAndBreakfast, marketUnit: .sachet),
        Ingredient(id: "milo", name: "Cocoa Drink (Milo / Bournvita)", category: .dairyAndBreakfast, marketUnit: .sachet),
        Ingredient(id: "tea_bags", name: "Tea Bags (Lipton)", category: .dairyAndBreakfast, marketUnit: .pack),
        Ingredient(id: "sugar", name: "Sugar", category: .dairyAndBreakfast, marketUnit: .sachet),

        // MARK: Snacks & Pantry
        Ingredient(id: "biscuit", name: "Biscuits", category: .snacksAndDrinks, marketUnit: .pack),
        Ingredient(id: "chin_chin", name: "Chin Chin / Light Snack", category: .snacksAndDrinks, marketUnit: .pack),
        Ingredient(id: "baking_powder", name: "Baking Powder", category: .snacksAndDrinks, marketUnit: .tin),
        Ingredient(id: "mayonnaise", name: "Mayonnaise / Salad Cream", category: .snacksAndDrinks, marketUnit: .bottle)
    ]

    static let meals: [Meal] = [
        // MARK: - Rice Dishes
        Meal(
            id: "rice_and_stew_egg",
            name: "White Rice, Stew & Boiled Egg",
            summary: "Everyday budget favorite with rich tomato stew and boiled egg.",
            category: .rice,
            allowedSlots: [.afternoon, .night],
            minimumTier: .conservative,
            batchGroup: "tomatoStew",
            prepMinutes: 10,
            cookMinutes: 30,
            ingredients: [
                r("rice", 0.20, 0.75, "cup", "parboiled"),
                r("tomatoes", 0.20, 2, "medium"),
                r("tatashe", 0.15, 0.5, "piece"),
                r("ata_rodo", 0.10, 1, "small"),
                r("onions", 0.15, 0.5, "medium bulb"),
                r("groundnut_oil", 0.04, 2, "tbsp"),
                r("tomato_paste", 0.20, 1, "tsp"),
                r("eggs", 0.034, 1, "egg", "boiled"),
                r("maggi", 0.04, 1, "seasoning cube"),
                r("salt", 0.01, 0.5, "tsp"),
                r("curry", 0.05, 0.25, "tsp"),
                r("thyme", 0.05, 0.25, "tsp")
            ],
            steps: [
                "Rinse rice well and boil in salted water for 18–22 minutes until tender.",
                "Boil egg in a small pot for 9 minutes, cool in water, and peel.",
                "Blend tomatoes, tatashe, ata rodo, and half an onion; simmer down until thick.",
                "Heat oil, sauté sliced onions, fry tomato paste for 2 minutes, then add blended pepper.",
                "Season with seasoning cube, curry, thyme, and salt. Simmer 12–15 minutes until oil floats."
            ]
        ),
        Meal(
            id: "rice_and_stew_fish",
            name: "White Rice, Stew & Titus Fish",
            summary: "Classic rice and stew paired with savory fried mackerel.",
            category: .rice,
            allowedSlots: [.afternoon, .night],
            minimumTier: .balanced,
            batchGroup: "tomatoStew",
            prepMinutes: 15,
            cookMinutes: 35,
            ingredients: [
                r("rice", 0.22, 1, "cup"),
                r("titus_fish", 0.50, 0.5, "medium fish"),
                r("tomatoes", 0.25, 2, "medium"),
                r("tatashe", 0.15, 0.5, "piece"),
                r("ata_rodo", 0.10, 1, "small"),
                r("onions", 0.15, 0.5, "medium bulb"),
                r("groundnut_oil", 0.05, 2.5, "tbsp"),
                r("tomato_paste", 0.25, 1, "tbsp"),
                r("maggi", 0.04, 1, "seasoning cube"),
                r("salt", 0.01, 0.5, "tsp"),
                r("curry", 0.05, 0.25, "tsp")
            ],
            steps: [
                "Clean fish, season with salt, half a seasoning cube, and sliced onion; boil briefly then fry until golden.",
                "Cook rinsed rice in lightly salted water until soft.",
                "Reduce blended tomatoes, tatashe, and ata rodo until thick.",
                "Fry tomato paste and onion in oil, add reduced pepper, fish stock, curry, and seasoning.",
                "Drop fried fish into the stew for the last 4 minutes so it absorbs the flavor."
            ]
        ),
        Meal(
            id: "rice_and_stew_beef",
            name: "White Rice, Beef Stew & Plantain",
            summary: "Sunday-style white rice with tender beef stew and sweet fried dodo.",
            category: .rice,
            allowedSlots: [.afternoon, .night],
            minimumTier: .lavish,
            batchGroup: "tomatoStew",
            prepMinutes: 20,
            cookMinutes: 45,
            ingredients: [
                r("rice", 0.22, 1, "cup"),
                r("beef", 0.20, 200, "g"),
                r("plantain", 0.50, 1, "small bunch", "sliced"),
                r("tomatoes", 0.25, 2, "medium"),
                r("tatashe", 0.20, 1, "piece"),
                r("ata_rodo", 0.10, 1, "small"),
                r("onions", 0.20, 0.5, "medium bulb"),
                r("groundnut_oil", 0.06, 3, "tbsp"),
                r("maggi", 0.06, 1.5, "seasoning cubes"),
                r("salt", 0.01, 0.5, "tsp"),
                r("curry", 0.05, 0.5, "tsp"),
                r("thyme", 0.05, 0.5, "tsp")
            ],
            steps: [
                "Season beef with onion, seasoning cube, thyme, curry, and salt. Simmer until tender; reserve the stock.",
                "Lightly brown beef in oil, then fry reduced pepper blend in the same oil until rich.",
                "Pour in beef stock and beef pieces; simmer 10 minutes.",
                "Boil rice until fluffy; fry salted plantain slices until golden and serve together."
            ]
        ),
        Meal(
            id: "jollof_rice_egg",
            name: "Smoky Jollof Rice & Egg",
            summary: "One-pot party-style jollof rice paired with boiled or fried egg.",
            category: .rice,
            allowedSlots: [.afternoon, .night],
            minimumTier: .conservative,
            prepMinutes: 15,
            cookMinutes: 35,
            ingredients: [
                r("rice", 0.22, 1, "cup"),
                r("tomato_paste", 0.35, 1, "tbsp"),
                r("tomatoes", 0.20, 1.5, "medium"),
                r("tatashe", 0.15, 0.5, "piece"),
                r("ata_rodo", 0.10, 1, "small"),
                r("onions", 0.18, 0.5, "medium bulb"),
                r("groundnut_oil", 0.05, 2, "tbsp"),
                r("eggs", 0.034, 1, "egg"),
                r("maggi", 0.04, 1, "seasoning cube"),
                r("curry", 0.06, 0.5, "tsp"),
                r("thyme", 0.06, 0.5, "tsp"),
                r("salt", 0.01, 0.5, "tsp")
            ],
            steps: [
                "Fry sliced onions in oil, stir in tomato paste for 4–5 minutes until sweet and dark.",
                "Add blended tomatoes, tatashe, and ata rodo; fry until oil begins to separate.",
                "Season with curry, thyme, seasoning cube, and salt. Add hot water just enough to cook rice.",
                "Stir in washed rice, cover tightly (foil helps), and cook on low heat until tender.",
                "Top with sliced raw onions for 2 minutes for that smoky aroma and serve with egg."
            ]
        ),
        Meal(
            id: "jollof_rice_chicken_plantain",
            name: "Jollof Rice, Chicken & Dodo",
            summary: "Classic weekend feast: smoky jollof, spiced chicken, and sweet plantain.",
            category: .rice,
            allowedSlots: [.afternoon, .night],
            minimumTier: .lavish,
            prepMinutes: 25,
            cookMinutes: 50,
            ingredients: [
                r("rice", 0.22, 1, "cup"),
                r("chicken", 0.25, 250, "g"),
                r("plantain", 0.50, 1, "small bunch"),
                r("tomato_paste", 0.40, 1.5, "tbsp"),
                r("tatashe", 0.20, 1, "piece"),
                r("ata_rodo", 0.10, 1, "small"),
                r("onions", 0.20, 0.5, "medium bulb"),
                r("ginger_garlic", 0.10, 1, "tsp", "grated"),
                r("groundnut_oil", 0.06, 3, "tbsp"),
                r("maggi", 0.06, 1.5, "seasoning cubes"),
                r("curry", 0.06, 0.5, "tsp"),
                r("thyme", 0.06, 0.5, "tsp"),
                r("salt", 0.01, 0.5, "tsp")
            ],
            steps: [
                "Steam chicken with ginger, garlic, onion, thyme, curry, salt, and seasoning cube; fry or grill until golden.",
                "Build your jollof base with tomato paste, blended tatashe/ata rodo, and reserved chicken stock.",
                "Steam washed rice covered tightly on low heat until fluffy and lightly smoky.",
                "Fry ripe plantain cubes and serve alongside chicken."
            ]
        ),
        Meal(
            id: "fried_rice",
            name: "Nigerian Fried Rice & Chicken",
            summary: "Colorful curry-kissed rice stir-fried with carrots, peas, and green pepper.",
            category: .rice,
            allowedSlots: [.afternoon, .night],
            minimumTier: .lavish,
            prepMinutes: 20,
            cookMinutes: 35,
            ingredients: [
                r("rice", 0.22, 1, "cup"),
                r("chicken", 0.22, 220, "g"),
                r("carrot", 0.25, 1, "small", "diced"),
                r("green_peas", 0.25, 2, "tbsp"),
                r("green_pepper", 0.25, 0.5, "piece", "diced"),
                r("onions", 0.15, 0.5, "small bulb"),
                r("groundnut_oil", 0.05, 2, "tbsp"),
                r("curry", 0.10, 1, "tsp"),
                r("thyme", 0.08, 0.5, "tsp"),
                r("maggi", 0.06, 1.5, "seasoning cubes"),
                r("salt", 0.01, 0.5, "tsp")
            ],
            steps: [
                "Season and boil chicken; strain the stock and cook rice in seasoned stock with curry and thyme until 85% done.",
                "Fry or air-fry chicken pieces.",
                "Stir-fry diced carrots, green peas, green pepper, and onions quickly in oil on high heat.",
                "Toss rice in batches with the veggies until glossy and fragrant."
            ]
        ),
        Meal(
            id: "coconut_rice",
            name: "Coconut Rice & Fried Fish",
            summary: "Aromatic rice cooked gently in fresh coconut milk with spicy pepper mix.",
            category: .rice,
            allowedSlots: [.afternoon, .night],
            minimumTier: .balanced,
            prepMinutes: 20,
            cookMinutes: 35,
            ingredients: [
                r("rice", 0.22, 1, "cup"),
                r("coconut", 0.25, 0.25, "coconut", "blended for milk"),
                r("titus_fish", 0.50, 0.5, "medium fish"),
                r("ata_rodo", 0.10, 1, "small"),
                r("onions", 0.15, 0.5, "medium bulb"),
                r("groundnut_oil", 0.03, 1.5, "tbsp"),
                r("maggi", 0.04, 1, "seasoning cube"),
                r("salt", 0.01, 0.5, "tsp"),
                r("curry", 0.05, 0.25, "tsp")
            ],
            steps: [
                "Blend coconut flesh with warm water and squeeze out rich coconut milk.",
                "Sauté onions and minced ata rodo lightly, add coconut milk, seasoning cube, curry, and salt.",
                "Pour in washed rice, cover, and cook gently on low heat until creamy and tender.",
                "Serve with seasoned fried fish."
            ]
        ),
        Meal(
            id: "rice_and_beans_palm_oil",
            name: "Concoction Rice & Beans",
            summary: "One-pot smoky palm-oil rice and beans with crayfish — cheap and deeply filling.",
            category: .rice,
            allowedSlots: [.afternoon, .night],
            minimumTier: .conservative,
            prepMinutes: 10,
            cookMinutes: 45,
            ingredients: [
                r("rice", 0.13, 0.5, "cup"),
                r("beans", 0.12, 0.5, "cup"),
                r("palm_oil", 0.05, 2, "tbsp"),
                r("crayfish", 0.08, 1, "tbsp"),
                r("dry_pepper", 0.10, 0.5, "tsp"),
                r("onions", 0.15, 0.5, "medium bulb"),
                r("maggi", 0.04, 1, "seasoning cube"),
                r("salt", 0.01, 0.5, "tsp")
            ],
            steps: [
                "Pick and boil beans until almost soft (about 25–30 minutes).",
                "Add washed rice, palm oil, chopped onions, ground crayfish, dry pepper, seasoning cube, and salt.",
                "Cover and cook on medium-low heat until all water absorbs and grains are soft."
            ]
        ),
        Meal(
            id: "rice_and_beans_stew",
            name: "White Rice & Beans with Stew",
            summary: "Hearty twin-staple plate with rich tomato stew and ponmo or fish.",
            category: .rice,
            allowedSlots: [.afternoon, .night],
            minimumTier: .balanced,
            batchGroup: "tomatoStew",
            prepMinutes: 10,
            cookMinutes: 45,
            ingredients: [
                r("rice", 0.12, 0.5, "cup"),
                r("beans", 0.12, 0.5, "cup"),
                r("ponmo", 0.25, 2, "pieces"),
                r("tomatoes", 0.20, 1.5, "medium"),
                r("ata_rodo", 0.10, 1, "small"),
                r("onions", 0.15, 0.5, "medium bulb"),
                r("groundnut_oil", 0.04, 2, "tbsp"),
                r("maggi", 0.04, 1, "seasoning cube"),
                r("salt", 0.01, 0.5, "tsp")
            ],
            steps: [
                "Boil beans until soft; boil rice separately (or add rice once beans are 75% soft).",
                "Prepare or reheat your batch tomato stew with sliced tender ponmo.",
                "Serve rice and beans side-by-side topped generously with stew."
            ]
        ),

        // MARK: - Beans & Legumes
        Meal(
            id: "beans_porridge",
            name: "Oloyin Beans Porridge",
            summary: "Sweet, creamy brown beans cooked down with palm oil, onions, and crayfish.",
            category: .beans,
            allowedSlots: [.afternoon, .night],
            minimumTier: .conservative,
            batchGroup: "beansPot",
            prepMinutes: 10,
            cookMinutes: 45,
            ingredients: [
                r("beans", 0.22, 1, "cup"),
                r("palm_oil", 0.05, 2, "tbsp"),
                r("onions", 0.18, 0.5, "medium bulb"),
                r("crayfish", 0.08, 1, "tbsp"),
                r("dry_pepper", 0.10, 0.5, "tsp"),
                r("maggi", 0.04, 1, "seasoning cube"),
                r("salt", 0.01, 0.5, "tsp")
            ],
            steps: [
                "Pick and rinse beans; boil in plenty of water until very soft.",
                "Reduce water slightly, then add chopped onions, palm oil, crayfish, pepper, seasoning cube, and salt.",
                "Simmer 10–12 minutes and mash lightly with a wooden spoon until creamy."
            ]
        ),
        Meal(
            id: "beans_and_plantain",
            name: "Beans & Fried Plantain (Dodo)",
            summary: "Comfort classic — creamy honey beans paired with caramelized ripe plantain.",
            category: .beans,
            allowedSlots: [.afternoon, .night],
            minimumTier: .conservative,
            batchGroup: "beansPot",
            prepMinutes: 12,
            cookMinutes: 45,
            ingredients: [
                r("beans", 0.20, 0.75, "cup"),
                r("plantain", 0.50, 1, "small bunch", "cubed"),
                r("palm_oil", 0.04, 1.5, "tbsp"),
                r("groundnut_oil", 0.03, 1.5, "tbsp", "for frying dodo"),
                r("onions", 0.15, 0.5, "medium bulb"),
                r("crayfish", 0.06, 0.5, "tbsp"),
                r("dry_pepper", 0.08, 0.5, "tsp"),
                r("maggi", 0.04, 1, "seasoning cube"),
                r("salt", 0.01, 0.5, "tsp")
            ],
            steps: [
                "Boil beans until soft and cook down with palm oil, onions, crayfish, pepper, and seasoning cube.",
                "Slice ripe plantain, sprinkle a pinch of salt, and fry in hot vegetable oil until golden brown.",
                "Serve hot beans with fried dodo on top."
            ]
        ),
        Meal(
            id: "beans_and_bread",
            name: "Beans & Agege-Style Bread",
            summary: "Protein-packed Nigerian combo — soft bread dipped into sweet seasoned beans.",
            category: .beans,
            allowedSlots: [.morning, .afternoon, .night],
            minimumTier: .conservative,
            batchGroup: "beansPot",
            prepMinutes: 5,
            cookMinutes: 40,
            ingredients: [
                r("beans", 0.18, 0.75, "cup"),
                r("bread", 0.25, 3, "thick slices"),
                r("palm_oil", 0.04, 1.5, "tbsp"),
                r("onions", 0.12, 0.25, "medium bulb"),
                r("dry_pepper", 0.08, 0.5, "tsp"),
                r("maggi", 0.04, 1, "seasoning cube"),
                r("salt", 0.01, 0.25, "tsp")
            ],
            steps: [
                "Cook brown beans until soft and slightly mashed with palm oil, onions, pepper, seasoning cube, and salt.",
                "Reheat a bowl (great from a batch beans pot) and enjoy with fresh sliced bread."
            ]
        ),
        Meal(
            id: "ewa_agoyin_plantain",
            name: "Mashed Beans, Spicy Sauce & Plantain",
            summary: "Ewa Agoyin-inspired mashed beans with dark pepper sauce and sweet plantain.",
            category: .beans,
            allowedSlots: [.afternoon, .night],
            minimumTier: .balanced,
            batchGroup: "beansPot",
            prepMinutes: 15,
            cookMinutes: 50,
            ingredients: [
                r("beans", 0.22, 1, "cup"),
                r("plantain", 0.50, 1, "small bunch"),
                r("palm_oil", 0.06, 3, "tbsp", "bleached"),
                r("onions", 0.25, 1, "small bulb", "sliced"),
                r("dry_pepper", 0.15, 1, "tsp"),
                r("maggi", 0.04, 1, "seasoning cube"),
                r("salt", 0.01, 0.5, "tsp")
            ],
            steps: [
                "Boil beans very soft, drain excess water, add salt, and mash smoothly.",
                "Bleach palm oil gently with lid covered, cool slightly, and fry sliced onions until deeply caramelized.",
                "Stir in dry pepper and seasoning cube; simmer 4 minutes until fragrant and dark.",
                "Spoon pepper sauce over mashed beans and serve with fried plantain."
            ]
        ),
        Meal(
            id: "beans_and_garri",
            name: "Beans & Soaked Garri",
            summary: "Ultra-budget comfort classic — hot beans porridge served beside cold garri.",
            category: .beans,
            allowedSlots: [.afternoon, .night],
            minimumTier: .conservative,
            batchGroup: "beansPot",
            prepMinutes: 5,
            cookMinutes: 40,
            ingredients: [
                r("beans", 0.18, 0.75, "cup"),
                r("garri", 0.12, 0.5, "cup"),
                r("palm_oil", 0.04, 1.5, "tbsp"),
                r("onions", 0.12, 0.25, "medium bulb"),
                r("dry_pepper", 0.08, 0.5, "tsp"),
                r("maggi", 0.04, 1, "seasoning cube"),
                r("salt", 0.01, 0.25, "tsp")
            ],
            steps: [
                "Prepare or reheat seasoned beans porridge.",
                "Soak garri in cool water briefly and enjoy alongside the hot beans."
            ]
        ),
        Meal(
            id: "moi_moi_and_pap",
            name: "Moi Moi & Hot Pap (Ogi)",
            summary: "Savory steamed bean pudding paired with silky warm ogi.",
            category: .beans,
            allowedSlots: [.morning, .night],
            minimumTier: .balanced,
            prepMinutes: 25,
            cookMinutes: 45,
            ingredients: [
                r("beans", 0.18, 0.75, "cup", "peeled"),
                r("pap_ogi", 0.35, 1, "serving"),
                r("tatashe", 0.15, 0.5, "piece"),
                r("ata_rodo", 0.08, 1, "small"),
                r("onions", 0.15, 0.5, "medium bulb"),
                r("groundnut_oil", 0.04, 2, "tbsp"),
                r("eggs", 0.034, 1, "egg", "boiled garnish"),
                r("maggi", 0.04, 1, "seasoning cube"),
                r("milk", 0.25, 1, "tbsp", "for pap"),
                r("sugar", 0.20, 1, "tsp", "optional"),
                r("salt", 0.01, 0.5, "tsp")
            ],
            steps: [
                "Peel soaked beans and blend smoothly with tatashe, ata rodo, onions, and warm water.",
                "Stir in oil, seasoning cube, and salt. Pour into greased cups/wraps with boiled egg slice.",
                "Steam covered for 35–40 minutes until firm in the center.",
                "Whisk ogi paste with cold water, pour in boiling water while stirring until smooth, and add milk."
            ]
        ),

        // MARK: - Swallows & Soups
        Meal(
            id: "amala_ewedu_stew",
            name: "Amala, Ewedu & Stew",
            summary: "Soft yam-flour amala served with silky ewedu and spicy pepper stew.",
            category: .swallow,
            allowedSlots: [.afternoon, .night],
            minimumTier: .conservative,
            batchGroup: "eweduSoup",
            prepMinutes: 15,
            cookMinutes: 25,
            ingredients: [
                r("yam_flour", 0.18, 1, "cup"),
                r("ewedu_leaf", 0.25, 1, "small bunch"),
                r("iru", 0.25, 0.5, "tsp"),
                r("crayfish", 0.08, 1, "tbsp"),
                r("ata_rodo", 0.10, 1, "small"),
                r("palm_oil", 0.03, 1, "tbsp"),
                r("ponmo", 0.25, 2, "pieces"),
                r("maggi", 0.04, 1, "seasoning cube"),
                r("salt", 0.01, 0.25, "tsp")
            ],
            steps: [
                "Pick and wash ewedu leaves; boil briefly until soft, then blend or whisk with ijabe until silky.",
                "Return to low heat with iru, crayfish, half seasoning cube, and a pinch of salt; simmer 3 minutes.",
                "Bring water to a boil, whisk in yam flour smoothly on low heat, cover 3 minutes with a splash of water, and turn until lump-free.",
                "Serve with pepper stew and ponmo."
            ]
        ),
        Meal(
            id: "amala_egusi",
            name: "Amala & Egusi Soup",
            summary: "Rich nutty melon soup paired with warm, smooth amala.",
            category: .swallow,
            allowedSlots: [.afternoon, .night],
            minimumTier: .balanced,
            batchGroup: "egusiSoup",
            prepMinutes: 15,
            cookMinutes: 35,
            ingredients: [
                r("yam_flour", 0.18, 1, "cup"),
                r("egusi", 0.35, 0.5, "cup"),
                r("efo_leaf", 0.25, 1, "handful"),
                r("palm_oil", 0.06, 2.5, "tbsp"),
                r("crayfish", 0.10, 1, "tbsp"),
                r("dried_fish", 0.30, 0.5, "piece"),
                r("onions", 0.15, 0.5, "medium bulb"),
                r("ata_rodo", 0.10, 1, "small"),
                r("maggi", 0.06, 1.5, "seasoning cubes"),
                r("salt", 0.01, 0.5, "tsp")
            ],
            steps: [
                "Mix ground egusi with a splash of water and grated onion to form a thick paste.",
                "Heat palm oil, drop spoonfuls of egusi paste, and fry gently for 5 minutes without scorching.",
                "Add blended pepper, water/stock, rinsed dried fish, crayfish, seasoning cubes, and salt; simmer 15 minutes.",
                "Stir in washed efo leaves for 3 minutes and serve with freshly turned amala."
            ]
        ),
        Meal(
            id: "eba_egusi",
            name: "Eba & Egusi Soup",
            summary: "Classic garri swallow with hearty egusi soup — ideal for batch-cooking.",
            category: .swallow,
            allowedSlots: [.afternoon, .night],
            minimumTier: .conservative,
            batchGroup: "egusiSoup",
            prepMinutes: 12,
            cookMinutes: 30,
            ingredients: [
                r("garri", 0.18, 1, "cup"),
                r("egusi", 0.35, 0.5, "cup"),
                r("efo_leaf", 0.25, 1, "handful"),
                r("palm_oil", 0.05, 2, "tbsp"),
                r("crayfish", 0.10, 1, "tbsp"),
                r("ponmo", 0.25, 2, "pieces"),
                r("ata_rodo", 0.10, 1, "small"),
                r("onions", 0.12, 0.5, "small bulb"),
                r("maggi", 0.04, 1, "seasoning cube"),
                r("salt", 0.01, 0.5, "tsp")
            ],
            steps: [
                "Cook egusi soup (or reheat from your batch pot) with ponmo, crayfish, and efo leaves.",
                "Pour boiling water into a bowl, sprinkle garri evenly, cover 1 minute, and turn smoothly into eba."
            ]
        ),
        Meal(
            id: "eba_okra_soup",
            name: "Eba & Fresh Okra Soup",
            summary: "Fast, fresh draw soup loaded with crayfish, palm oil, and pepper.",
            category: .swallow,
            allowedSlots: [.afternoon, .night],
            minimumTier: .conservative,
            batchGroup: "okraSoup",
            prepMinutes: 10,
            cookMinutes: 20,
            ingredients: [
                r("garri", 0.18, 1, "cup"),
                r("okra", 0.30, 8, "pods", "chopped"),
                r("palm_oil", 0.04, 1.5, "tbsp"),
                r("crayfish", 0.10, 1, "tbsp"),
                r("titus_fish", 0.35, 0.5, "small piece"),
                r("ata_rodo", 0.10, 1, "small"),
                r("iru", 0.20, 0.5, "tsp"),
                r("maggi", 0.04, 1, "seasoning cube"),
                r("salt", 0.01, 0.5, "tsp")
            ],
            steps: [
                "Chop or grate okra finely.",
                "Boil fish with seasoning cube, iru, pepper, and salt for 8 minutes.",
                "Add palm oil, crayfish, and okra; cook uncovered for 4–5 minutes so it stays vibrant and mucilaginous.",
                "Make hot eba and serve right away."
            ]
        ),
        Meal(
            id: "semo_ogbono",
            name: "Semovita & Ogbono Soup",
            summary: "Silky, rich draw soup with smooth semovita — stretches easily across days.",
            category: .swallow,
            allowedSlots: [.afternoon, .night],
            minimumTier: .balanced,
            batchGroup: "ogbonoSoup",
            prepMinutes: 12,
            cookMinutes: 30,
            ingredients: [
                r("semo", 0.15, 1, "cup"),
                r("ogbono", 0.30, 3, "tbsp"),
                r("palm_oil", 0.05, 2, "tbsp"),
                r("efo_leaf", 0.20, 1, "handful"),
                r("crayfish", 0.10, 1, "tbsp"),
                r("ponmo", 0.25, 2, "pieces"),
                r("dried_fish", 0.25, 0.5, "piece"),
                r("ata_rodo", 0.10, 1, "small"),
                r("maggi", 0.04, 1, "seasoning cube"),
                r("salt", 0.01, 0.5, "tsp")
            ],
            steps: [
                "Dissolve ground ogbono in warm palm oil on very low heat until smooth.",
                "Add hot stock/water gradually while stirring continuously so it draws smoothly without lumps.",
                "Add pepper, crayfish, ponmo, dried fish, seasoning cube, and salt; simmer uncovered 15 minutes.",
                "Finish with chopped efo leaves and serve with smooth semovita."
            ]
        ),
        Meal(
            id: "poundo_efo_riro",
            name: "Poundo Yam & Efo Riro",
            summary: "Vibrant Yoruba vegetable stew packed with iru, crayfish, and fish or beef.",
            category: .swallow,
            allowedSlots: [.afternoon, .night],
            minimumTier: .lavish,
            batchGroup: "efoRiro",
            prepMinutes: 20,
            cookMinutes: 30,
            ingredients: [
                r("poundo_yam", 0.20, 1, "cup"),
                r("efo_leaf", 0.50, 1, "bunch", "blanched"),
                r("tatashe", 0.25, 1, "piece"),
                r("ata_rodo", 0.12, 1, "small"),
                r("onions", 0.18, 0.5, "medium bulb"),
                r("palm_oil", 0.06, 2.5, "tbsp"),
                r("iru", 0.30, 1, "tsp"),
                r("crayfish", 0.12, 1.5, "tbsp"),
                r("beef", 0.18, 180, "g"),
                r("maggi", 0.06, 1.5, "seasoning cubes"),
                r("salt", 0.01, 0.5, "tsp")
            ],
            steps: [
                "Wash, chop, and blanch efo leaves in hot water for 2 minutes; squeeze out excess water.",
                "Heat palm oil, sauté sliced onions and iru until aromatic, then fry coarse blended tatashe and ata rodo.",
                "Add cooked beef, crayfish, seasoning cubes, and salt; simmer 8 minutes.",
                "Fold in blanched efo leaves for 3 minutes and serve with smooth poundo yam."
            ]
        ),
        Meal(
            id: "semo_efo_riro",
            name: "Semovita & Efo Riro",
            summary: "Nutrient-rich vegetable stew paired with soft semovita.",
            category: .swallow,
            allowedSlots: [.afternoon, .night],
            minimumTier: .balanced,
            batchGroup: "efoRiro",
            prepMinutes: 15,
            cookMinutes: 30,
            ingredients: [
                r("semo", 0.15, 1, "cup"),
                r("efo_leaf", 0.40, 0.75, "bunch"),
                r("tatashe", 0.20, 1, "piece"),
                r("ata_rodo", 0.10, 1, "small"),
                r("onions", 0.15, 0.5, "medium bulb"),
                r("palm_oil", 0.05, 2, "tbsp"),
                r("iru", 0.25, 0.5, "tsp"),
                r("crayfish", 0.10, 1, "tbsp"),
                r("titus_fish", 0.40, 0.5, "piece"),
                r("maggi", 0.04, 1, "seasoning cube"),
                r("salt", 0.01, 0.5, "tsp")
            ],
            steps: [
                "Heat palm oil, fry onions and iru, then cook down blended tatashe and ata rodo.",
                "Add cooked fish, crayfish, seasoning cube, and salt; simmer briefly.",
                "Fold in blanched efo leaves for 3 minutes and serve with hot semovita."
            ]
        ),
        Meal(
            id: "amala_okra_fish",
            name: "Amala & Okra Soup with Fish",
            summary: "Light, fast draw soup paired with soft yam-flour swallow.",
            category: .swallow,
            allowedSlots: [.afternoon, .night],
            minimumTier: .conservative,
            batchGroup: "okraSoup",
            prepMinutes: 10,
            cookMinutes: 20,
            ingredients: [
                r("yam_flour", 0.18, 1, "cup"),
                r("okra", 0.30, 8, "pods"),
                r("titus_fish", 0.40, 0.5, "piece"),
                r("palm_oil", 0.04, 1.5, "tbsp"),
                r("crayfish", 0.10, 1, "tbsp"),
                r("ata_rodo", 0.10, 1, "small"),
                r("maggi", 0.04, 1, "seasoning cube"),
                r("salt", 0.01, 0.5, "tsp")
            ],
            steps: [
                "Simmer fish with pepper, seasoning cube, and salt.",
                "Stir in palm oil, crayfish, and chopped okra; cook 4 minutes uncovered.",
                "Prepare hot amala and serve together."
            ]
        ),

        // MARK: - Yam & Potato
        Meal(
            id: "yam_and_egg_sauce",
            name: "Boiled Yam & Egg Sauce",
            summary: "Classic weekend breakfast or easy dinner with fluffy yam and peppery eggs.",
            category: .yamAndPotato,
            allowedSlots: [.morning, .afternoon, .night],
            minimumTier: .balanced,
            prepMinutes: 10,
            cookMinutes: 25,
            ingredients: [
                r("yam", 0.25, 4, "slices"),
                r("eggs", 0.067, 2, "eggs"),
                r("tomatoes", 0.20, 1.5, "medium", "diced"),
                r("ata_rodo", 0.08, 1, "small", "minced"),
                r("onions", 0.15, 0.5, "medium bulb", "diced"),
                r("groundnut_oil", 0.04, 2, "tbsp"),
                r("maggi", 0.04, 0.5, "seasoning cube"),
                r("salt", 0.01, 0.5, "tsp")
            ],
            steps: [
                "Peel yam, cut into thick slices, rinse, and boil in lightly salted water until fork-tender.",
                "Heat oil, sauté diced onions, tomatoes, and ata rodo for 5 minutes until softened.",
                "Whisk eggs with salt and half seasoning cube, pour over veggies, and scramble softly until just set."
            ]
        ),
        Meal(
            id: "yam_porridge_asaro",
            name: "Yam Porridge (Asaro)",
            summary: "Creamy one-pot yam simmered in palm oil, pepper, crayfish, and greens.",
            category: .yamAndPotato,
            allowedSlots: [.afternoon, .night],
            minimumTier: .conservative,
            prepMinutes: 12,
            cookMinutes: 30,
            ingredients: [
                r("yam", 0.28, 1, "large chunk", "cubed"),
                r("palm_oil", 0.05, 2, "tbsp"),
                r("tatashe", 0.15, 0.5, "piece"),
                r("ata_rodo", 0.10, 1, "small"),
                r("onions", 0.15, 0.5, "medium bulb"),
                r("crayfish", 0.10, 1, "tbsp"),
                r("efo_leaf", 0.15, 0.5, "handful", "optional"),
                r("maggi", 0.04, 1, "seasoning cube"),
                r("salt", 0.01, 0.5, "tsp")
            ],
            steps: [
                "Boil yam cubes with water just covering them.",
                "Once half-soft, add palm oil, blended tatashe/ata rodo, onions, crayfish, seasoning cube, and salt.",
                "Cook until very tender, mash a few cubes to thicken the sauce, and stir in greens right at the end."
            ]
        ),
        Meal(
            id: "boiled_yam_palm_oil",
            name: "Boiled Yam & Pepper Palm Oil",
            summary: "Quick, low-cost, satisfying meal with spicy fried palm-oil dip.",
            category: .yamAndPotato,
            allowedSlots: [.morning, .afternoon, .night],
            minimumTier: .conservative,
            prepMinutes: 8,
            cookMinutes: 20,
            ingredients: [
                r("yam", 0.25, 4, "slices"),
                r("palm_oil", 0.05, 2, "tbsp"),
                r("onions", 0.15, 0.5, "medium bulb"),
                r("ata_rodo", 0.10, 1, "small"),
                r("crayfish", 0.06, 0.5, "tbsp"),
                r("maggi", 0.02, 0.5, "seasoning cube"),
                r("salt", 0.01, 0.5, "tsp")
            ],
            steps: [
                "Boil peeled yam slices in salted water until soft.",
                "Warm palm oil (don't smoke), sauté onions and minced ata rodo with crayfish and seasoning cube for 3 minutes.",
                "Serve hot yam for dipping into the fragrant pepper oil."
            ]
        ),
        Meal(
            id: "yam_and_stew",
            name: "Boiled Yam & Tomato Stew",
            summary: "Great way to reuse your batch tomato stew without cooking rice again.",
            category: .yamAndPotato,
            allowedSlots: [.afternoon, .night],
            minimumTier: .conservative,
            batchGroup: "tomatoStew",
            prepMinutes: 8,
            cookMinutes: 22,
            ingredients: [
                r("yam", 0.25, 4, "slices"),
                r("tomatoes", 0.20, 1.5, "medium"),
                r("ata_rodo", 0.10, 1, "small"),
                r("onions", 0.12, 0.5, "small bulb"),
                r("groundnut_oil", 0.04, 1.5, "tbsp"),
                r("maggi", 0.04, 1, "seasoning cube"),
                r("salt", 0.01, 0.5, "tsp")
            ],
            steps: [
                "Boil yam slices in salted water until tender.",
                "Reheat tomato stew from your batch pot and spoon generously over the yam."
            ]
        ),
        Meal(
            id: "sweet_potato_egg_sauce",
            name: "Sweet Potato & Egg Sauce",
            summary: "Underrated sweet-and-savory Nigerian combo — ready in 25 minutes.",
            category: .yamAndPotato,
            allowedSlots: [.morning, .night],
            minimumTier: .conservative,
            prepMinutes: 10,
            cookMinutes: 20,
            ingredients: [
                r("sweet_potato", 0.35, 350, "g"),
                r("eggs", 0.067, 2, "eggs"),
                r("tomatoes", 0.15, 1, "medium"),
                r("onions", 0.12, 0.5, "small bulb"),
                r("ata_rodo", 0.08, 1, "small"),
                r("groundnut_oil", 0.03, 1.5, "tbsp"),
                r("maggi", 0.04, 0.5, "seasoning cube"),
                r("salt", 0.01, 0.5, "tsp")
            ],
            steps: [
                "Peel and slice sweet potato; boil with a pinch of salt for 12–15 minutes until tender.",
                "Sauté diced tomato, onion, and ata rodo in oil, then scramble in beaten eggs with seasoning."
            ]
        ),
        Meal(
            id: "irish_potato_fish_stew",
            name: "Boiled Irish Potato & Fish Sauce",
            summary: "Comforting alternative to yam when you want something lighter at night.",
            category: .yamAndPotato,
            allowedSlots: [.afternoon, .night],
            minimumTier: .balanced,
            batchGroup: "tomatoStew",
            prepMinutes: 12,
            cookMinutes: 25,
            ingredients: [
                r("irish_potato", 0.35, 350, "g"),
                r("titus_fish", 0.40, 0.5, "piece"),
                r("tomatoes", 0.20, 1.5, "medium"),
                r("onions", 0.15, 0.5, "medium bulb"),
                r("groundnut_oil", 0.04, 1.5, "tbsp"),
                r("maggi", 0.04, 1, "seasoning cube"),
                r("salt", 0.01, 0.5, "tsp")
            ],
            steps: [
                "Peel and cube Irish potatoes; boil in salted water for 15 minutes until soft.",
                "Warm or make quick tomato-fish sauce and serve spooned over the hot potatoes."
            ]
        ),

        // MARK: - Plantain Combos
        Meal(
            id: "plantain_and_egg",
            name: "Fried Plantain & Scrambled Egg",
            summary: "Quick golden dodo paired with juicy peppered eggs — always hits the spot.",
            category: .plantain,
            allowedSlots: [.morning, .night],
            minimumTier: .balanced,
            prepMinutes: 8,
            cookMinutes: 15,
            ingredients: [
                r("plantain", 1.0, 1, "small bunch", "sliced"),
                r("eggs", 0.067, 2, "eggs"),
                r("tomatoes", 0.15, 1, "small"),
                r("onions", 0.12, 0.25, "medium bulb"),
                r("ata_rodo", 0.08, 1, "small"),
                r("groundnut_oil", 0.05, 2.5, "tbsp"),
                r("maggi", 0.02, 0.5, "seasoning cube"),
                r("salt", 0.01, 0.25, "tsp")
            ],
            steps: [
                "Slice ripe plantain diagonally, sprinkle a pinch of salt, and fry until golden on both sides.",
                "Pour off excess oil leaving 1 tbsp; sauté diced onion, tomato, and ata rodo.",
                "Pour in seasoned beaten eggs and scramble softly. Serve hot with plantain."
            ]
        ),
        Meal(
            id: "boiled_plantain_fish_stew",
            name: "Boiled Plantain & Fish Stew",
            summary: "Soft boiled plantain (less oil!) paired with rich savory fish stew.",
            category: .plantain,
            allowedSlots: [.afternoon, .night],
            minimumTier: .conservative,
            batchGroup: "tomatoStew",
            prepMinutes: 8,
            cookMinutes: 22,
            ingredients: [
                r("plantain", 1.0, 1, "small bunch", "semi-ripe or ripe"),
                r("titus_fish", 0.40, 0.5, "piece"),
                r("tomatoes", 0.20, 1.5, "medium"),
                r("ata_rodo", 0.10, 1, "small"),
                r("onions", 0.12, 0.5, "small bulb"),
                r("palm_oil", 0.04, 1.5, "tbsp"),
                r("maggi", 0.04, 1, "seasoning cube"),
                r("salt", 0.01, 0.5, "tsp")
            ],
            steps: [
                "Peel plantain, cut into chunks, and boil in lightly salted water for 12–15 minutes until soft.",
                "Serve with warm peppered fish stew."
            ]
        ),
        Meal(
            id: "plantain_porridge",
            name: "Plantain Porridge",
            summary: "Savory-sweet one-pot plantain simmered with palm oil, crayfish, and greens.",
            category: .plantain,
            allowedSlots: [.afternoon, .night],
            minimumTier: .balanced,
            prepMinutes: 10,
            cookMinutes: 25,
            ingredients: [
                r("plantain", 1.0, 1, "small bunch", "semi-ripe, cubed"),
                r("palm_oil", 0.05, 2, "tbsp"),
                r("crayfish", 0.10, 1, "tbsp"),
                r("onions", 0.15, 0.5, "medium bulb"),
                r("ata_rodo", 0.10, 1, "small"),
                r("efo_leaf", 0.20, 0.5, "handful"),
                r("dried_fish", 0.25, 0.5, "piece"),
                r("maggi", 0.04, 1, "seasoning cube"),
                r("salt", 0.01, 0.5, "tsp")
            ],
            steps: [
                "Simmer cubed plantain with just enough water to cover, plus onions, ata rodo, dried fish, and crayfish.",
                "Stir in palm oil, seasoning cube, and salt; cook until thick and tender.",
                "Fold in washed efo leaves for 2 minutes before serving."
            ]
        ),
        Meal(
            id: "fried_plantain_stew_egg",
            name: "Fried Plantain, Pepper Sauce & Egg",
            summary: "Indulgent, quick night meal when you want big flavor fast.",
            category: .plantain,
            allowedSlots: [.night, .afternoon],
            minimumTier: .balanced,
            batchGroup: "tomatoStew",
            prepMinutes: 10,
            cookMinutes: 18,
            ingredients: [
                r("plantain", 1.0, 1, "small bunch"),
                r("eggs", 0.034, 1, "egg", "boiled or fried"),
                r("tomatoes", 0.18, 1.5, "medium"),
                r("ata_rodo", 0.10, 1, "small"),
                r("onions", 0.12, 0.5, "small bulb"),
                r("groundnut_oil", 0.05, 2.5, "tbsp"),
                r("maggi", 0.02, 0.5, "seasoning cube"),
                r("salt", 0.01, 0.25, "tsp")
            ],
            steps: [
                "Fry sliced ripe plantain until golden and caramelized.",
                "Top with spicy warmed tomato-pepper sauce and boiled or sunny-side-up egg."
            ]
        ),

        // MARK: - Pasta & Noodles
        Meal(
            id: "jollof_spaghetti_egg",
            name: "Jollof Spaghetti & Egg",
            summary: "One-pot spicy tomato spaghetti that beats plain boiled pasta every time.",
            category: .pastaAndNoodles,
            allowedSlots: [.afternoon, .night],
            minimumTier: .conservative,
            prepMinutes: 10,
            cookMinutes: 25,
            ingredients: [
                r("spaghetti", 0.50, 0.5, "pack"),
                r("tomato_paste", 0.35, 1, "tbsp"),
                r("tomatoes", 0.15, 1, "medium"),
                r("ata_rodo", 0.10, 1, "small"),
                r("onions", 0.15, 0.5, "medium bulb"),
                r("groundnut_oil", 0.04, 2, "tbsp"),
                r("eggs", 0.034, 1, "egg"),
                r("maggi", 0.04, 1, "seasoning cube"),
                r("curry", 0.05, 0.25, "tsp"),
                r("thyme", 0.05, 0.25, "tsp"),
                r("salt", 0.01, 0.5, "tsp")
            ],
            steps: [
                "Fry onions and tomato paste in oil for 3 minutes, then add blended tomato and ata rodo.",
                "Season with curry, thyme, seasoning cube, and salt; add boiling water.",
                "Snap spaghetti in half, immerse, cover, and cook 10–12 minutes until glossy and al dente.",
                "Serve with boiled or fried egg."
            ]
        ),
        Meal(
            id: "stirfry_spaghetti_veggies",
            name: "Stir-Fry Spaghetti & Chicken",
            summary: "Bright Nigerian stir-fry spaghetti with crunchy carrots, green pepper, and chicken.",
            category: .pastaAndNoodles,
            allowedSlots: [.afternoon, .night],
            minimumTier: .lavish,
            prepMinutes: 15,
            cookMinutes: 25,
            ingredients: [
                r("spaghetti", 0.50, 0.5, "pack"),
                r("chicken", 0.18, 180, "g", "diced"),
                r("carrot", 0.25, 1, "small", "julienned"),
                r("green_pepper", 0.25, 0.5, "piece", "sliced"),
                r("onions", 0.15, 0.5, "medium bulb"),
                r("ata_rodo", 0.08, 1, "small"),
                r("groundnut_oil", 0.05, 2, "tbsp"),
                r("curry", 0.06, 0.5, "tsp"),
                r("thyme", 0.06, 0.5, "tsp"),
                r("maggi", 0.04, 1, "seasoning cube"),
                r("salt", 0.01, 0.5, "tsp")
            ],
            steps: [
                "Boil spaghetti in salted water until 90% tender; drain.",
                "Stir-fry seasoned chicken strips until browned.",
                "Toss in onions, carrots, green pepper, and ata rodo for 2 minutes on high heat.",
                "Add drained spaghetti with a splash of chicken stock and stir-fry 3 minutes."
            ]
        ),
        Meal(
            id: "spaghetti_and_sardine",
            name: "Spaghetti & Sardine Sauce",
            summary: "Fast 20-minute weeknight dinner — savory, flaky sardines over peppery pasta.",
            category: .pastaAndNoodles,
            allowedSlots: [.afternoon, .night],
            minimumTier: .balanced,
            prepMinutes: 6,
            cookMinutes: 16,
            ingredients: [
                r("spaghetti", 0.50, 0.5, "pack"),
                r("sardine", 0.50, 0.5, "tin"),
                r("onions", 0.12, 0.5, "small bulb"),
                r("ata_rodo", 0.08, 1, "small"),
                r("tomatoes", 0.15, 1, "medium"),
                r("maggi", 0.02, 0.5, "seasoning cube"),
                r("salt", 0.01, 0.25, "tsp")
            ],
            steps: [
                "Boil spaghetti until tender and drain.",
                "Use the oil from the sardine tin to sauté sliced onion, diced tomato, and pepper.",
                "Flake in sardines, season lightly, and toss the spaghetti straight into the pan."
            ]
        ),
        Meal(
            id: "loaded_noodles_egg",
            name: "Loaded Noodles, Veggies & Egg",
            summary: "Upgraded instant noodles with egg, carrots, onions, and fresh pepper.",
            category: .pastaAndNoodles,
            allowedSlots: [.morning, .night],
            minimumTier: .conservative,
            prepMinutes: 5,
            cookMinutes: 10,
            ingredients: [
                r("noodles", 1.0, 1, "pack"),
                r("eggs", 0.034, 1, "egg"),
                r("onions", 0.10, 0.25, "medium bulb"),
                r("ata_rodo", 0.06, 0.5, "small"),
                r("carrot", 0.12, 0.5, "small", "grated"),
                r("groundnut_oil", 0.02, 1, "tsp")
            ],
            steps: [
                "Boil noodles briefly (2 minutes) and drain if stir-frying, or keep a little broth.",
                "Sauté sliced onions, pepper, and grated carrot in 1 tsp oil; add noodle seasoning.",
                "Toss in noodles and top with a fried or poached egg."
            ]
        ),
        Meal(
            id: "noodles_and_plantain",
            name: "Stir-Fry Noodles & Fried Plantain",
            summary: "Spicy stir-fry noodles balanced with sweet caramelized dodo.",
            category: .pastaAndNoodles,
            allowedSlots: [.afternoon, .night],
            minimumTier: .balanced,
            prepMinutes: 8,
            cookMinutes: 15,
            ingredients: [
                r("noodles", 1.0, 1, "pack"),
                r("plantain", 0.50, 1, "small bunch"),
                r("eggs", 0.034, 1, "egg"),
                r("onions", 0.10, 0.25, "medium bulb"),
                r("ata_rodo", 0.08, 1, "small"),
                r("groundnut_oil", 0.04, 2, "tbsp")
            ],
            steps: [
                "Fry sliced ripe plantain until golden; set aside.",
                "Stir-fry onions, pepper, noodles, and seasoning packet quickly in 1 tsp oil.",
                "Serve topped with egg and fried plantain."
            ]
        ),

        // MARK: - Bread, Tea & Breakfast
        Meal(
            id: "bread_and_tea_milk",
            name: "Bread & Tea (Milk)",
            summary: "Simple everyday Nigerian comfort — fresh bread with warm sweetened milk.",
            category: .breadAndBreakfast,
            allowedSlots: [.morning, .night],
            minimumTier: .conservative,
            prepMinutes: 2,
            cookMinutes: 3,
            ingredients: [
                r("bread", 0.25, 3, "slices"),
                r("milk", 1.0, 1, "sachet"),
                r("sugar", 0.25, 1, "tsp", "optional")
            ],
            steps: [
                "Boil a mug of water.",
                "Dissolve milk (and sugar if you like) in the hot water until smooth and creamy.",
                "Enjoy warm with sliced bread."
            ]
        ),
        Meal(
            id: "bread_egg_tea",
            name: "Bread, Fried Egg & Tea",
            summary: "Classic Nigerian morning fuel — hot tea, milky cocoa, bread, and egg.",
            category: .breadAndBreakfast,
            allowedSlots: [.morning, .night],
            minimumTier: .conservative,
            prepMinutes: 5,
            cookMinutes: 10,
            ingredients: [
                r("bread", 0.25, 3, "slices"),
                r("eggs", 0.034, 1, "egg"),
                r("milk", 0.35, 1, "tbsp"),
                r("milo", 0.35, 1, "tbsp"),
                r("sugar", 0.25, 1, "tsp"),
                r("onions", 0.08, 2, "tbsp", "diced"),
                r("ata_rodo", 0.05, 0.5, "small"),
                r("groundnut_oil", 0.02, 1, "tbsp"),
                r("salt", 0.01, 0.25, "tsp")
            ],
            steps: [
                "Whisk egg with salt, diced onions, and minced pepper; fry in 1 tbsp oil until golden.",
                "Mix milk, cocoa drink, and sugar into a mug of hot water.",
                "Serve warm with fresh or toasted bread."
            ]
        ),
        Meal(
            id: "bread_and_sardine",
            name: "Bread & Sardine Spread",
            summary: "No-cook 3-minute breakfast or late-night fix with creamy sardine mash.",
            category: .breadAndBreakfast,
            allowedSlots: [.morning, .night],
            minimumTier: .balanced,
            prepMinutes: 5,
            cookMinutes: 0,
            ingredients: [
                r("bread", 0.25, 3, "slices"),
                r("sardine", 0.35, 0.5, "tin"),
                r("mayonnaise", 0.03, 1, "tsp", "optional"),
                r("onions", 0.06, 1, "tbsp", "finely diced"),
                r("ata_rodo", 0.04, 0.25, "small", "optional")
            ],
            steps: [
                "Drain sardines, mash with a fork alongside finely diced onion, pepper, and optional mayonnaise.",
                "Spread onto fresh or toasted bread slices."
            ]
        ),
        Meal(
            id: "bread_and_baked_beans",
            name: "Toasted Bread & Baked Beans",
            summary: "Quick warm comfort meal when you want zero stress in the kitchen.",
            category: .breadAndBreakfast,
            allowedSlots: [.morning, .night],
            minimumTier: .lavish,
            prepMinutes: 3,
            cookMinutes: 6,
            ingredients: [
                r("bread", 0.25, 3, "slices"),
                r("baked_beans", 0.50, 0.5, "tin"),
                r("butter", 0.04, 1, "tsp"),
                r("eggs", 0.034, 1, "egg", "optional")
            ],
            steps: [
                "Toast bread slices lightly and spread butter.",
                "Warm baked beans gently in a small saucepan with a pinch of pepper if desired.",
                "Spoon warm beans onto toast and pair with egg if you like."
            ]
        ),
        Meal(
            id: "akara_and_pap",
            name: "Akara & Hot Pap (Ogi)",
            summary: "Crispy golden bean fritters paired with silky warm pap and milk.",
            category: .breadAndBreakfast,
            allowedSlots: [.morning],
            minimumTier: .conservative,
            prepMinutes: 20,
            cookMinutes: 15,
            ingredients: [
                r("beans", 0.15, 0.5, "cup", "peeled"),
                r("pap_ogi", 0.35, 1, "serving"),
                r("onions", 0.12, 0.25, "medium bulb"),
                r("ata_rodo", 0.08, 1, "small"),
                r("groundnut_oil", 0.05, 3, "tbsp", "for frying"),
                r("milk", 0.30, 1, "tbsp"),
                r("sugar", 0.20, 1, "tsp"),
                r("salt", 0.01, 0.25, "tsp")
            ],
            steps: [
                "Blend peeled soaked beans with onion, pepper, and very little water until thick.",
                "Whip batter vigorously for 2–3 minutes so akara fries fluffy; add salt right before frying.",
                "Scoop spoonfuls into hot oil and fry until golden brown on all sides.",
                "Make smooth hot pap, sweeten with milk and sugar, and serve right away."
            ]
        ),
        Meal(
            id: "bread_and_akara",
            name: "Bread & Crispy Akara",
            summary: "Classic Nigerian street-style sandwich — crunchy akara tucked in soft bread.",
            category: .breadAndBreakfast,
            allowedSlots: [.morning, .afternoon],
            minimumTier: .conservative,
            prepMinutes: 18,
            cookMinutes: 12,
            ingredients: [
                r("bread", 0.25, 3, "slices"),
                r("beans", 0.15, 0.5, "cup", "peeled"),
                r("onions", 0.10, 0.25, "medium bulb"),
                r("ata_rodo", 0.08, 1, "small"),
                r("groundnut_oil", 0.05, 3, "tbsp"),
                r("salt", 0.01, 0.25, "tsp")
            ],
            steps: [
                "Blend and whip peeled beans with onion, ata rodo, and salt.",
                "Fry into crispy golden akara balls.",
                "Tuck warm akara inside sliced bread."
            ]
        ),
        Meal(
            id: "oats_milk_banana",
            name: "Creamy Oats, Milk & Banana",
            summary: "Wholesome, filling warm breakfast that keeps energy steady all morning.",
            category: .breadAndBreakfast,
            allowedSlots: [.morning],
            minimumTier: .balanced,
            prepMinutes: 3,
            cookMinutes: 7,
            ingredients: [
                r("oats", 0.12, 0.5, "cup"),
                r("milk", 0.40, 2, "tbsp"),
                r("banana", 0.18, 1, "banana", "sliced"),
                r("sugar", 0.20, 1, "tsp", "optional"),
                r("salt", 0.01, 0.1, "pinch")
            ],
            steps: [
                "Simmer oats with water and a tiny pinch of salt for 5 minutes until creamy.",
                "Stir in milk and sugar if using; top with sliced ripe banana."
            ]
        ),
        Meal(
            id: "cornflakes_milk",
            name: "Cornflakes & Cold Milk",
            summary: "Zero-cook weekday morning shortcut when you're rushing out.",
            category: .breadAndBreakfast,
            allowedSlots: [.morning],
            minimumTier: .balanced,
            prepMinutes: 2,
            cookMinutes: 0,
            ingredients: [
                r("cornflakes", 0.15, 1, "bowl"),
                r("milk", 0.40, 2, "tbsp"),
                r("sugar", 0.20, 1, "tsp", "optional")
            ],
            steps: [
                "Dissolve milk powder in cool water (or use cold liquid milk).",
                "Pour over cornflakes with a light sprinkle of sugar."
            ]
        ),
        Meal(
            id: "pancakes_and_tea",
            name: "Nigerian Peppered Pancakes & Tea",
            summary: "Soft, slightly sweet spiced pancakes made with flour, egg, milk, and onion.",
            category: .breadAndBreakfast,
            allowedSlots: [.morning],
            minimumTier: .balanced,
            prepMinutes: 8,
            cookMinutes: 15,
            ingredients: [
                r("flour", 0.10, 0.75, "cup"),
                r("eggs", 0.034, 1, "egg"),
                r("milk", 0.35, 1.5, "tbsp"),
                r("sugar", 0.25, 1.5, "tsp"),
                r("baking_powder", 0.03, 0.25, "tsp"),
                r("onions", 0.06, 1, "tbsp", "finely grated"),
                r("ata_rodo", 0.04, 0.25, "small", "optional"),
                r("groundnut_oil", 0.03, 1.5, "tbsp"),
                r("tea_bags", 0.05, 1, "tea bag")
            ],
            steps: [
                "Whisk flour, baking powder, sugar, egg, milk, and water into a thin pourable batter.",
                "Stir in finely grated onion and a hint of pepper if you enjoy savory-sweet Nigerian pancakes.",
                "Cook thin rounds in a lightly oiled pan until golden on both sides. Serve with hot tea."
            ]
        ),
        Meal(
            id: "tea_and_biscuit",
            name: "Hot Milo / Tea & Biscuits",
            summary: "Budget light breakfast or late-evening snack when you don't want heavy food.",
            category: .breadAndBreakfast,
            allowedSlots: [.morning, .night],
            minimumTier: .conservative,
            prepMinutes: 3,
            cookMinutes: 3,
            ingredients: [
                r("biscuit", 1.0, 1, "pack"),
                r("milk", 0.35, 1, "tbsp"),
                r("milo", 0.35, 1, "tbsp"),
                r("sugar", 0.25, 1, "tsp")
            ],
            steps: [
                "Boil water and dissolve milk, cocoa drink, and sugar.",
                "Serve hot alongside biscuits."
            ]
        ),

        // MARK: - Garri & Light Meals
        Meal(
            id: "garri_groundnut_milk",
            name: "Soaked Garri, Groundnuts & Milk",
            summary: "Ice-cold Ijebu garri soaked with roasted groundnuts, milk, and sugar.",
            category: .garriAndLight,
            allowedSlots: [.afternoon, .night],
            minimumTier: .conservative,
            prepMinutes: 3,
            cookMinutes: 0,
            ingredients: [
                r("garri", 0.15, 0.75, "cup"),
                r("groundnut", 0.25, 2, "tbsp"),
                r("milk", 0.35, 1.5, "tbsp"),
                r("sugar", 0.25, 1, "tsp")
            ],
            steps: [
                "Rinse garri quickly in cool water and pour off excess chaff.",
                "Add fresh cold water, dissolve milk and sugar, and top with crunchy groundnuts."
            ]
        ),
        Meal(
            id: "garri_fish_snack",
            name: "Soaked Garri & Fried Fish",
            summary: "Crispy savory fried mackerel beside chilled garri — classic budget supper.",
            category: .garriAndLight,
            allowedSlots: [.afternoon, .night],
            minimumTier: .balanced,
            prepMinutes: 8,
            cookMinutes: 12,
            ingredients: [
                r("garri", 0.15, 0.75, "cup"),
                r("titus_fish", 0.40, 0.5, "piece"),
                r("groundnut_oil", 0.03, 1.5, "tbsp"),
                r("groundnut", 0.15, 1, "tbsp"),
                r("sugar", 0.20, 1, "tsp", "optional"),
                r("salt", 0.01, 0.25, "tsp")
            ],
            steps: [
                "Season fish lightly and fry until crispy on the outside.",
                "Soak garri in cold water with groundnuts (and sugar if you prefer) and enjoy with the hot fish."
            ]
        ),
        Meal(
            id: "biscuit_milk_snack",
            name: "Biscuits, Milk & Banana",
            summary: "Zero-gas light meal for days when you barely want to eat.",
            category: .garriAndLight,
            allowedSlots: [.morning, .afternoon],
            minimumTier: .conservative,
            prepMinutes: 2,
            cookMinutes: 0,
            ingredients: [
                r("biscuit", 1.0, 1, "pack"),
                r("milk", 0.30, 1, "tbsp"),
                r("banana", 0.15, 1, "banana")
            ],
            steps: [
                "Mix milk with cool or warm water.",
                "Enjoy with biscuits and a fresh ripe banana."
            ]
        ),
        Meal(
            id: "garri_and_sugar",
            name: "Soaked Garri & Sugar",
            summary: "Classic ice-cold soaked garri with a spoon of sugar — instant zero-gas refreshment.",
            category: .garriAndLight,
            allowedSlots: [.morning, .afternoon, .night],
            minimumTier: .conservative,
            prepMinutes: 2,
            cookMinutes: 0,
            ingredients: [
                r("garri", 0.15, 0.75, "cup"),
                r("sugar", 0.15, 1, "tbsp")
            ],
            steps: [
                "Pour garri into a bowl and rinse briefly with cold water to remove floating chaff.",
                "Top up with cold water, stir in sugar to taste, and enjoy immediately."
            ]
        ),
        Meal(
            id: "biscuit_and_milk",
            name: "Biscuits & Milk",
            summary: "Quick zero-gas biscuit and milk meal — no banana or cocoa needed.",
            category: .garriAndLight,
            allowedSlots: [.morning, .afternoon, .night],
            minimumTier: .conservative,
            prepMinutes: 2,
            cookMinutes: 0,
            ingredients: [
                r("biscuit", 0.25, 1, "small pack"),
                r("milk", 1.0, 1, "sachet"),
                r("sugar", 0.10, 1, "tsp", "optional")
            ],
            steps: [
                "Mix milk with warm or cold water (and sugar if you like).",
                "Enjoy with your favorite biscuits."
            ]
        ),
        Meal(
            id: "pepper_soup_plantain",
            name: "Chicken Pepper Soup & Boiled Plantain",
            summary: "Warm aromatic broth spiced with pepper-soup blend and soft plantain.",
            category: .garriAndLight,
            allowedSlots: [.night],
            minimumTier: .lavish,
            batchGroup: "pepperSoup",
            prepMinutes: 12,
            cookMinutes: 30,
            ingredients: [
                r("chicken", 0.22, 220, "g"),
                r("plantain", 0.50, 1, "small bunch", "semi-ripe"),
                r("pepper_soup_spice", 0.35, 1, "tsp"),
                r("ata_rodo", 0.10, 1, "small"),
                r("onions", 0.15, 0.5, "medium bulb"),
                r("ginger_garlic", 0.10, 1, "tsp"),
                r("maggi", 0.04, 1, "seasoning cube"),
                r("salt", 0.01, 0.5, "tsp")
            ],
            steps: [
                "Combine chicken pieces, chopped onion, ginger/garlic, seasoning cube, and salt in a pot with a little water; steam 8 minutes.",
                "Add more water, pepper soup spice, and ata rodo; simmer until chicken is tender and broth is fragrant.",
                "Add peeled plantain chunks in the last 12 minutes so they cook right in the spicy broth."
            ]
        ),
        Meal(
            id: "fish_pepper_soup_yam",
            name: "Fish Pepper Soup & Yam",
            summary: "Light, comforting evening bowl — spicy mackerel broth with soft yam cubes.",
            category: .garriAndLight,
            allowedSlots: [.night],
            minimumTier: .balanced,
            batchGroup: "pepperSoup",
            prepMinutes: 10,
            cookMinutes: 25,
            ingredients: [
                r("titus_fish", 0.50, 0.5, "medium fish"),
                r("yam", 0.20, 3, "small slices"),
                r("pepper_soup_spice", 0.35, 1, "tsp"),
                r("ata_rodo", 0.10, 1, "small"),
                r("onions", 0.12, 0.5, "small bulb"),
                r("maggi", 0.04, 1, "seasoning cube"),
                r("salt", 0.01, 0.5, "tsp")
            ],
            steps: [
                "Bring seasoned water with yam cubes, onion, pepper soup spice, and ata rodo to a boil until yam softens.",
                "Gently drop in cleaned fish pieces and simmer 8–10 minutes without breaking the fish apart."
            ]
        ),

        // MARK: - Added Fun & Varied Lagos Meals (Zero New Kitchen Items)
        Meal(
            id: "egg_fried_rice",
            name: "Egg Fried Rice",
            summary: "Fast golden curry-fried rice tossed with scrambled egg, carrots, peas & green pepper.",
            category: .rice,
            allowedSlots: [.afternoon, .night],
            minimumTier: .conservative,
            prepMinutes: 10,
            cookMinutes: 20,
            ingredients: [
                r("rice", 0.22, 1, "cup"),
                r("eggs", 0.067, 2, "eggs"),
                r("carrot", 0.25, 1, "small", "diced"),
                r("green_peas", 0.25, 2, "tbsp"),
                r("green_pepper", 0.20, 0.5, "piece", "diced"),
                r("onions", 0.15, 0.5, "small bulb"),
                r("groundnut_oil", 0.04, 2, "tbsp"),
                r("curry", 0.08, 0.5, "tsp"),
                r("thyme", 0.06, 0.25, "tsp"),
                r("maggi", 0.04, 1, "seasoning cube"),
                r("salt", 0.01, 0.5, "tsp")
            ],
            steps: [
                "Cook washed rice in lightly salted water with curry, thyme, and seasoning cube until just tender; let steam off.",
                "Scramble beaten eggs quickly in hot oil and set aside.",
                "Stir-fry diced carrots, green peas, green pepper, and onions for 2 minutes on high heat.",
                "Toss in the cooked rice and scrambled eggs; stir-fry 3 minutes until glossy and fragrant."
            ]
        ),
        Meal(
            id: "ofada_style_rice_ayamase",
            name: "Ofada-Style Rice & Green Pepper Sauce",
            summary: "Smoky palm-oil pepper sauce with iru, onions, boiled egg, and tender beef.",
            category: .rice,
            allowedSlots: [.afternoon, .night],
            minimumTier: .lavish,
            batchGroup: "pepperSauce",
            prepMinutes: 15,
            cookMinutes: 35,
            ingredients: [
                r("rice", 0.22, 1, "cup"),
                r("green_pepper", 0.50, 2, "pieces", "coarse blend"),
                r("ata_rodo", 0.15, 2, "small"),
                r("onions", 0.20, 0.5, "medium bulb"),
                r("palm_oil", 0.06, 3, "tbsp", "bleached"),
                r("iru", 0.30, 1, "tsp"),
                r("crayfish", 0.10, 1, "tbsp"),
                r("beef", 0.16, 160, "g"),
                r("eggs", 0.034, 1, "egg", "boiled"),
                r("maggi", 0.04, 1, "seasoning cube"),
                r("salt", 0.01, 0.5, "tsp")
            ],
            steps: [
                "Boil rice until tender; boil egg and cook beef with onion, seasoning cube, and salt until soft.",
                "Bleach palm oil gently with the lid covered for 6 minutes; cool slightly before adding sliced onions and iru.",
                "Fry coarse-blended green peppers and ata rodo until oil separates cleanly.",
                "Stir in crayfish, cooked beef, and seasoning; simmer 8 minutes and serve over rice with boiled egg."
            ]
        ),
        Meal(
            id: "native_palm_oil_rice",
            name: "Native Palm-Oil Rice & Smoked Fish",
            summary: "Rich party-style palm-oil rice loaded with dried fish, crayfish, iru & greens.",
            category: .rice,
            allowedSlots: [.afternoon, .night],
            minimumTier: .balanced,
            prepMinutes: 12,
            cookMinutes: 30,
            ingredients: [
                r("rice", 0.22, 1, "cup"),
                r("dried_fish", 0.45, 1, "small piece"),
                r("palm_oil", 0.05, 2.5, "tbsp"),
                r("crayfish", 0.12, 1.5, "tbsp"),
                r("iru", 0.25, 0.5, "tsp"),
                r("tatashe", 0.15, 0.5, "piece"),
                r("ata_rodo", 0.10, 1, "small"),
                r("onions", 0.15, 0.5, "medium bulb"),
                r("efo_leaf", 0.20, 0.5, "handful"),
                r("maggi", 0.04, 1, "seasoning cube"),
                r("salt", 0.01, 0.5, "tsp")
            ],
            steps: [
                "Heat palm oil, sauté sliced onions and iru, then fry blended tatashe and ata rodo until thick.",
                "Add cleaned dried fish, ground crayfish, seasoning cube, salt, and hot water.",
                "Stir in washed rice, cover tightly, and cook on low heat until tender.",
                "Fold in washed chopped efo leaves for 2 minutes before serving."
            ]
        ),
        Meal(
            id: "coconut_jollof_rice",
            name: "Coconut Jollof Rice",
            summary: "Creamy fresh coconut milk meets smoky jollof tomato base for a weekend upgrade.",
            category: .rice,
            allowedSlots: [.afternoon, .night],
            minimumTier: .balanced,
            prepMinutes: 18,
            cookMinutes: 35,
            ingredients: [
                r("rice", 0.22, 1, "cup"),
                r("coconut", 0.25, 0.25, "coconut", "blended for milk"),
                r("tomato_paste", 0.30, 1, "tbsp"),
                r("tomatoes", 0.18, 1.5, "medium"),
                r("ata_rodo", 0.10, 1, "small"),
                r("onions", 0.15, 0.5, "medium bulb"),
                r("groundnut_oil", 0.04, 2, "tbsp"),
                r("curry", 0.06, 0.5, "tsp"),
                r("thyme", 0.06, 0.5, "tsp"),
                r("maggi", 0.04, 1, "seasoning cube"),
                r("salt", 0.01, 0.5, "tsp")
            ],
            steps: [
                "Blend coconut with warm water and strain out rich coconut milk.",
                "Fry onions and tomato paste in oil, then reduce blended tomatoes and ata rodo.",
                "Add coconut milk, curry, thyme, seasoning cube, and salt; stir in washed rice.",
                "Cover tightly and steam on low heat until fluffy and aromatic."
            ]
        ),
        Meal(
            id: "rice_sweetcorn_fish",
            name: "Rice, Sweetcorn & Peppered Fish",
            summary: "Bright, quick rice bowl paired with flaky sweetcorn and crispy fried Titus.",
            category: .rice,
            allowedSlots: [.afternoon, .night],
            minimumTier: .balanced,
            prepMinutes: 10,
            cookMinutes: 25,
            ingredients: [
                r("rice", 0.22, 1, "cup"),
                r("titus_fish", 0.45, 0.5, "medium fish"),
                r("green_peas", 0.30, 3, "tbsp", "sweetcorn/peas"),
                r("ata_rodo", 0.08, 1, "small"),
                r("onions", 0.12, 0.5, "small bulb"),
                r("groundnut_oil", 0.04, 2, "tbsp"),
                r("curry", 0.05, 0.25, "tsp"),
                r("maggi", 0.04, 1, "seasoning cube"),
                r("salt", 0.01, 0.5, "tsp")
            ],
            steps: [
                "Cook rinsed rice with a pinch of curry and salt until soft.",
                "Season Titus fish and fry until golden; toss briefly in minced onion and pepper.",
                "Fold warmed sweetcorn/peas into the rice and serve with the peppered fish."
            ]
        ),
        Meal(
            id: "french_toast_tea",
            name: "French Toast & Hot Tea",
            summary: "Golden egg-dipped bread with a hint of milk & sugar — cozy weekend breakfast.",
            category: .breadAndBreakfast,
            allowedSlots: [.morning],
            minimumTier: .conservative,
            prepMinutes: 5,
            cookMinutes: 10,
            ingredients: [
                r("bread", 0.25, 3, "slices"),
                r("eggs", 0.034, 1, "egg"),
                r("milk", 0.35, 1.5, "tbsp"),
                r("sugar", 0.25, 1, "tsp"),
                r("butter", 0.05, 1, "tsp"),
                r("tea_bags", 0.05, 1, "tea bag")
            ],
            steps: [
                "Whisk egg, milk, and a pinch of sugar in a shallow bowl.",
                "Dip bread slices briefly on both sides so they soak without getting soggy.",
                "Toast in a buttered pan over medium-low heat until golden brown on each side. Serve with hot tea."
            ]
        ),
        Meal(
            id: "pepper_omelette_toast",
            name: "Pepper Omelette & Buttered Toast",
            summary: "Fluffy Nigerian onion-pepper omelette draped over warm buttered toast.",
            category: .breadAndBreakfast,
            allowedSlots: [.morning, .night],
            minimumTier: .conservative,
            prepMinutes: 5,
            cookMinutes: 8,
            ingredients: [
                r("bread", 0.25, 2, "slices"),
                r("eggs", 0.067, 2, "eggs"),
                r("onions", 0.08, 2, "tbsp", "diced"),
                r("ata_rodo", 0.06, 0.5, "small"),
                r("tomatoes", 0.10, 0.5, "small", "diced"),
                r("butter", 0.05, 1, "tsp"),
                r("groundnut_oil", 0.02, 1, "tbsp"),
                r("salt", 0.01, 0.25, "tsp")
            ],
            steps: [
                "Lightly toast bread slices and spread butter.",
                "Whisk eggs with salt, diced onions, tomato, and minced ata rodo.",
                "Cook in a lightly oiled pan until edges set, fold gently, and serve over toast."
            ]
        ),
        Meal(
            id: "sardine_egg_toastie",
            name: "Sardine & Egg Toastie",
            summary: "Crispy toasted sandwich filled with savory mashed sardine and fried egg.",
            category: .breadAndBreakfast,
            allowedSlots: [.morning, .night],
            minimumTier: .balanced,
            prepMinutes: 5,
            cookMinutes: 8,
            ingredients: [
                r("bread", 0.25, 2, "slices"),
                r("sardine", 0.35, 0.5, "tin"),
                r("eggs", 0.034, 1, "egg"),
                r("onions", 0.06, 1, "tbsp", "diced"),
                r("ata_rodo", 0.05, 0.25, "small"),
                r("butter", 0.05, 1, "tsp")
            ],
            steps: [
                "Mash drained sardines with finely diced onion and pepper.",
                "Fry egg lightly, layer egg and sardine mix between two buttered bread slices.",
                "Press and toast in a dry skillet for 2 minutes per side until crisp and golden."
            ]
        ),
        Meal(
            id: "plantain_pancakes",
            name: "Plantain Pancakes (Ogede)",
            summary: "Naturally sweet, soft mashed ripe plantain pancakes paired with hot tea.",
            category: .plantain,
            allowedSlots: [.morning],
            minimumTier: .balanced,
            prepMinutes: 8,
            cookMinutes: 12,
            ingredients: [
                r("plantain", 0.50, 1, "small bunch", "overripe"),
                r("flour", 0.08, 0.5, "cup"),
                r("eggs", 0.034, 1, "egg"),
                r("milk", 0.30, 1.5, "tbsp"),
                r("baking_powder", 0.03, 0.25, "tsp"),
                r("groundnut_oil", 0.03, 1.5, "tbsp"),
                r("tea_bags", 0.05, 1, "tea bag")
            ],
            steps: [
                "Mash ripe plantain smoothly with a fork.",
                "Whisk in egg, milk, flour, and baking powder to form a smooth batter.",
                "Cook small golden rounds in a lightly oiled pan on medium-low heat. Serve with hot tea."
            ]
        ),
        Meal(
            id: "bread_and_dodo",
            name: "Bread & Fried Plantain (Dodo)",
            summary: "Iconic Lagos sweet-and-soft comfort combo — zero fuss, big smile.",
            category: .plantain,
            allowedSlots: [.morning, .night],
            minimumTier: .conservative,
            prepMinutes: 5,
            cookMinutes: 12,
            ingredients: [
                r("bread", 0.25, 3, "slices"),
                r("plantain", 1.0, 1, "small bunch", "ripe"),
                r("groundnut_oil", 0.05, 2.5, "tbsp"),
                r("salt", 0.01, 0.25, "tsp")
            ],
            steps: [
                "Slice ripe plantain, sprinkle a pinch of salt, and fry until golden and caramelized.",
                "Tuck warm dodo right into fresh sliced bread (or serve with a cup of hot tea)."
            ]
        ),
        Meal(
            id: "weekend_yam_plantain_egg",
            name: "Weekend Combo: Yam, Dodo & Egg Sauce",
            summary: "The ultimate Saturday/Sunday Nigerian brunch plate.",
            category: .yamAndPotato,
            allowedSlots: [.morning, .afternoon],
            minimumTier: .balanced,
            prepMinutes: 10,
            cookMinutes: 25,
            ingredients: [
                r("yam", 0.18, 3, "slices"),
                r("plantain", 0.50, 1, "small bunch"),
                r("eggs", 0.067, 2, "eggs"),
                r("tomatoes", 0.15, 1, "medium"),
                r("onions", 0.12, 0.5, "small bulb"),
                r("ata_rodo", 0.08, 1, "small"),
                r("groundnut_oil", 0.05, 2.5, "tbsp"),
                r("maggi", 0.02, 0.5, "seasoning cube"),
                r("salt", 0.01, 0.5, "tsp")
            ],
            steps: [
                "Boil salted yam slices until fork-tender.",
                "Fry ripe plantain slices until golden brown.",
                "Sauté diced tomato, onion, and ata rodo, then softly scramble seasoned eggs. Plate all three together."
            ]
        ),
        Meal(
            id: "yam_chips_egg_sauce",
            name: "Yam Chips (Fries) & Egg Sauce",
            summary: "Crispy golden fried yam sticks dipped into savory peppered egg sauce.",
            category: .yamAndPotato,
            allowedSlots: [.morning, .night],
            minimumTier: .conservative,
            prepMinutes: 10,
            cookMinutes: 18,
            ingredients: [
                r("yam", 0.25, 1, "chunk", "cut into sticks"),
                r("eggs", 0.067, 2, "eggs"),
                r("tomatoes", 0.15, 1, "medium"),
                r("ata_rodo", 0.08, 1, "small"),
                r("onions", 0.12, 0.5, "small bulb"),
                r("groundnut_oil", 0.06, 3, "tbsp"),
                r("maggi", 0.02, 0.5, "seasoning cube"),
                r("salt", 0.01, 0.5, "tsp")
            ],
            steps: [
                "Peel yam, cut into thick chip strips, toss in salted water, drain and pat dry.",
                "Fry yam strips until crisp and golden outside, fluffy inside.",
                "Sauté diced tomato, onion, and pepper, then scramble seasoned eggs for dipping."
            ]
        ),
        Meal(
            id: "yam_chips_peppered_chicken",
            name: "Yam Chips & Peppered Chicken",
            summary: "Friday-night treat: crispy yam fries beside sticky spicy peppered chicken.",
            category: .yamAndPotato,
            allowedSlots: [.night, .afternoon],
            minimumTier: .lavish,
            prepMinutes: 15,
            cookMinutes: 30,
            ingredients: [
                r("yam", 0.25, 1, "chunk", "cut into sticks"),
                r("chicken", 0.22, 220, "g"),
                r("tatashe", 0.15, 0.5, "piece"),
                r("ata_rodo", 0.10, 1, "small"),
                r("onions", 0.15, 0.5, "medium bulb"),
                r("ginger_garlic", 0.08, 1, "tsp"),
                r("groundnut_oil", 0.06, 3, "tbsp"),
                r("maggi", 0.04, 1, "seasoning cube"),
                r("salt", 0.01, 0.5, "tsp")
            ],
            steps: [
                "Season and boil chicken with ginger, garlic, onion, and seasoning cube; fry until crisp.",
                "Toss fried chicken in sautéed coarse pepper blend for 3 minutes until glossy.",
                "Fry salted yam strips until golden and serve hot together."
            ]
        ),
        Meal(
            id: "dodo_peppered_fish",
            name: "Dodo & Peppered Titus Fish",
            summary: "Sweet caramelized plantain paired with crispy spicy fried mackerel.",
            category: .plantain,
            allowedSlots: [.night, .afternoon],
            minimumTier: .balanced,
            prepMinutes: 10,
            cookMinutes: 20,
            ingredients: [
                r("plantain", 1.0, 1, "small bunch"),
                r("titus_fish", 0.50, 0.5, "medium fish"),
                r("tatashe", 0.12, 0.5, "piece"),
                r("ata_rodo", 0.10, 1, "small"),
                r("onions", 0.15, 0.5, "small bulb"),
                r("groundnut_oil", 0.06, 3, "tbsp"),
                r("maggi", 0.04, 1, "seasoning cube"),
                r("salt", 0.01, 0.5, "tsp")
            ],
            steps: [
                "Season fish and fry until crispy.",
                "Fry ripe plantain cubes until golden.",
                "Sauté coarse pepper and onion in 1 tbsp oil with seasoning cube, then toss fish inside to coat."
            ]
        ),
        Meal(
            id: "dodo_peppered_chicken",
            name: "Dodo & Peppered Chicken",
            summary: "Weekend Lagos lounge classic made at home — sweet dodo and spicy chicken.",
            category: .plantain,
            allowedSlots: [.night, .afternoon],
            minimumTier: .lavish,
            prepMinutes: 15,
            cookMinutes: 30,
            ingredients: [
                r("plantain", 1.0, 1, "small bunch"),
                r("chicken", 0.25, 250, "g"),
                r("tatashe", 0.15, 0.5, "piece"),
                r("ata_rodo", 0.12, 1.5, "small"),
                r("onions", 0.15, 0.5, "medium bulb"),
                r("ginger_garlic", 0.08, 1, "tsp"),
                r("groundnut_oil", 0.06, 3, "tbsp"),
                r("maggi", 0.04, 1, "seasoning cube"),
                r("salt", 0.01, 0.5, "tsp")
            ],
            steps: [
                "Steam chicken with ginger, garlic, onion, and seasoning cube; fry until crisp.",
                "Toss fried chicken in rich sautéed pepper-onion sauce.",
                "Fry sweet ripe plantain cubes and serve together."
            ]
        ),
        Meal(
            id: "sweet_potato_fries_sardine",
            name: "Sweet Potato Fries & Sardine Dip",
            summary: "Fast sweet-and-savory evening snack meal with crispy fries and spicy sardine.",
            category: .yamAndPotato,
            allowedSlots: [.night, .afternoon],
            minimumTier: .balanced,
            prepMinutes: 8,
            cookMinutes: 15,
            ingredients: [
                r("sweet_potato", 0.35, 350, "g", "cut into strips"),
                r("sardine", 0.50, 0.5, "tin"),
                r("ata_rodo", 0.08, 1, "small"),
                r("onions", 0.10, 0.25, "medium bulb"),
                r("groundnut_oil", 0.05, 2.5, "tbsp"),
                r("salt", 0.01, 0.25, "tsp")
            ],
            steps: [
                "Cut peeled sweet potato into thin strips, salt lightly, and fry until golden and crisp.",
                "Warm sardines with minced onion and ata rodo in a pan for a quick savory dip."
            ]
        ),
        Meal(
            id: "puff_puff_hot_cocoa",
            name: "Puff-Puff & Hot Cocoa",
            summary: "Fun weekend sweet treat — pillowy fried dough balls with warm milky Milo.",
            category: .garriAndLight,
            allowedSlots: [.morning, .afternoon],
            minimumTier: .conservative,
            prepMinutes: 10,
            cookMinutes: 15,
            ingredients: [
                r("flour", 0.12, 0.75, "cup"),
                r("sugar", 0.30, 2, "tbsp"),
                r("baking_powder", 0.05, 0.5, "tsp"),
                r("milk", 0.35, 1.5, "tbsp"),
                r("milo", 0.35, 1, "tbsp"),
                r("groundnut_oil", 0.06, 3, "tbsp", "for frying"),
                r("salt", 0.01, 0.1, "pinch")
            ],
            steps: [
                "Mix flour, sugar, baking powder, pinch of salt, and warm water into a thick smooth batter.",
                "Drop rounded spoonfuls into hot oil on medium heat and fry until golden brown all over.",
                "Serve warm with hot milky cocoa."
            ]
        ),
        Meal(
            id: "jollof_spaghetti_fish",
            name: "Jollof Spaghetti & Fried Fish",
            summary: "Rich one-pot tomato spaghetti elevated with crispy seasoned Titus fish.",
            category: .pastaAndNoodles,
            allowedSlots: [.afternoon, .night],
            minimumTier: .balanced,
            prepMinutes: 10,
            cookMinutes: 25,
            ingredients: [
                r("spaghetti", 0.50, 0.5, "pack"),
                r("titus_fish", 0.45, 0.5, "medium fish"),
                r("tomato_paste", 0.35, 1, "tbsp"),
                r("tomatoes", 0.15, 1, "medium"),
                r("ata_rodo", 0.10, 1, "small"),
                r("onions", 0.15, 0.5, "medium bulb"),
                r("groundnut_oil", 0.05, 2.5, "tbsp"),
                r("curry", 0.05, 0.25, "tsp"),
                r("thyme", 0.05, 0.25, "tsp"),
                r("maggi", 0.04, 1, "seasoning cube"),
                r("salt", 0.01, 0.5, "tsp")
            ],
            steps: [
                "Season and fry Titus fish until crispy; set aside.",
                "Fry onions and tomato paste, add blended tomato and pepper, curry, thyme, and seasoning cube.",
                "Simmer snapped spaghetti in hot water inside the sauce until glossy and tender; top with fish."
            ]
        ),
        Meal(
            id: "loaded_noodles_sardine",
            name: "Loaded Noodles & Sardines",
            summary: "Super-fast spicy upgraded noodles tossed with flaky oil-rich sardines.",
            category: .pastaAndNoodles,
            allowedSlots: [.morning, .afternoon, .night],
            minimumTier: .balanced,
            prepMinutes: 4,
            cookMinutes: 8,
            ingredients: [
                r("noodles", 1.0, 1, "pack"),
                r("sardine", 0.50, 0.5, "tin"),
                r("onions", 0.10, 0.25, "medium bulb"),
                r("ata_rodo", 0.08, 1, "small"),
                r("carrot", 0.12, 0.5, "small", "grated")
            ],
            steps: [
                "Boil noodles 2 minutes and drain lightly.",
                "Sauté sliced onion, pepper, and grated carrot in oil from the sardine tin.",
                "Add seasoning packet, noodles, and flaked sardines; toss 1 minute on high heat."
            ]
        ),
        Meal(
            id: "irish_potato_fish_pottage",
            name: "Irish Potato & Fish Pottage",
            summary: "Cozy, creamy one-pot potato porridge with dried fish, crayfish & fresh greens.",
            category: .yamAndPotato,
            allowedSlots: [.night],
            minimumTier: .balanced,
            prepMinutes: 10,
            cookMinutes: 25,
            ingredients: [
                r("irish_potato", 0.38, 380, "g", "cubed"),
                r("dried_fish", 0.35, 0.5, "piece"),
                r("palm_oil", 0.04, 1.5, "tbsp"),
                r("crayfish", 0.10, 1, "tbsp"),
                r("onions", 0.15, 0.5, "medium bulb"),
                r("ata_rodo", 0.10, 1, "small"),
                r("efo_leaf", 0.20, 0.5, "handful"),
                r("maggi", 0.04, 1, "seasoning cube"),
                r("salt", 0.01, 0.5, "tsp")
            ],
            steps: [
                "Boil cubed Irish potatoes with water just covering them, onions, ata rodo, dried fish, and crayfish.",
                "Add palm oil, seasoning cube, and salt; simmer until potatoes are creamy and mash a few to thicken.",
                "Fold in washed chopped efo leaves for 2 minutes before serving."
            ]
        ),
        Meal(
            id: "white_rice_and_egusi",
            name: "White Rice & Egusi Soup",
            summary: "Fluffy parboiled white rice paired with rich melon seed soup from your soup pot.",
            category: .rice,
            allowedSlots: [.afternoon, .night],
            minimumTier: .balanced,
            batchGroup: "egusiSoup",
            prepMinutes: 10,
            cookMinutes: 20,
            ingredients: [
                r("rice", 0.30, 1.25, "cup"),
                r("egusi", 0.35, 0.35, "cup"),
                r("titus_fish", 0.45, 0.5, "piece"),
                r("efo_leaf", 0.25, 0.5, "handful"),
                r("palm_oil", 0.05, 2, "tbsp"),
                r("ata_rodo", 0.10, 1, "small"),
                r("onions", 0.15, 0.5, "medium bulb"),
                r("maggi", 0.04, 1, "seasoning cube"),
                r("salt", 0.01, 0.5, "tsp")
            ],
            steps: [
                "Rinse and boil parboiled rice with a pinch of salt until fluffy.",
                "Warm a portion of your Egusi soup pot and spoon generously over the rice."
            ]
        ),
        Meal(
            id: "white_rice_and_efo_riro",
            name: "White Rice & Efo Riro",
            summary: "Hot white rice topped with savory palm-oil spinach stew (Efo Riro).",
            category: .rice,
            allowedSlots: [.afternoon, .night],
            minimumTier: .balanced,
            batchGroup: "efoRiro",
            prepMinutes: 10,
            cookMinutes: 20,
            ingredients: [
                r("rice", 0.30, 1.25, "cup"),
                r("efo_leaf", 0.40, 1, "bunch"),
                r("dried_fish", 0.40, 0.5, "piece"),
                r("ponmo", 0.30, 2, "pieces"),
                r("palm_oil", 0.05, 2, "tbsp"),
                r("tomatoes", 0.15, 1, "medium"),
                r("ata_rodo", 0.10, 1, "small"),
                r("onions", 0.15, 0.5, "medium bulb"),
                r("maggi", 0.04, 1, "seasoning cube"),
                r("salt", 0.01, 0.5, "tsp")
            ],
            steps: [
                "Boil parboiled rice until tender and drain well.",
                "Serve hot alongside your freshly warmed Efo Riro soup pot."
            ]
        ),
        Meal(
            id: "white_rice_and_okra",
            name: "White Rice & Okra Soup",
            summary: "Simple comfort combo: steamed white rice with freshly cooked fish okra soup.",
            category: .rice,
            allowedSlots: [.afternoon, .night],
            minimumTier: .conservative,
            batchGroup: "okraSoup",
            prepMinutes: 10,
            cookMinutes: 20,
            ingredients: [
                r("rice", 0.30, 1.25, "cup"),
                r("okra", 0.35, 0.5, "wrap"),
                r("titus_fish", 0.40, 0.5, "piece"),
                r("ponmo", 0.25, 2, "pieces"),
                r("palm_oil", 0.04, 1.5, "tbsp"),
                r("ata_rodo", 0.10, 1, "small"),
                r("onions", 0.15, 0.5, "medium bulb"),
                r("maggi", 0.04, 1, "seasoning cube"),
                r("salt", 0.01, 0.5, "tsp")
            ],
            steps: [
                "Boil white rice until fluffy.",
                "Warm your Okra soup pot gently and serve over rice."
            ]
        )
    ]

    /// Standard 1-pot Nigerian stew & soup batch recipes counted ONCE on Market when scheduled.
    static let batchPots: [BatchPotTemplate] = [
        BatchPotTemplate(
            id: "pot_chicken_stew",
            kind: .stew,
            name: "Chicken Tomato Stew",
            ingredients: [
                r("chicken", 1.0, 1, "kg"),
                r("tomatoes", 2.0, 2, "wraps"),
                r("ata_rodo", 1.0, 1, "wrap"),
                r("tomato_paste", 2.0, 2, "sachets"),
                r("onions", 1.0, 1, "wrap"),
                r("groundnut_oil", 0.25, 1, "quarter bottle"),
                r("curry", 0.20, 1, "tbsp"),
                r("thyme", 0.20, 1, "tbsp"),
                r("maggi", 0.15, 4, "seasoning cubes"),
                r("salt", 0.05, 1, "tsp")
            ]
        ),
        BatchPotTemplate(
            id: "pot_fish_stew",
            kind: .stew,
            name: "Titus Fish Stew",
            ingredients: [
                r("titus_fish", 2.0, 2, "pieces"),
                r("tomatoes", 2.0, 2, "wraps"),
                r("ata_rodo", 1.0, 1, "wrap"),
                r("tomato_paste", 2.0, 2, "sachets"),
                r("onions", 1.0, 1, "wrap"),
                r("groundnut_oil", 0.25, 1, "quarter bottle"),
                r("curry", 0.20, 1, "tbsp"),
                r("thyme", 0.20, 1, "tbsp"),
                r("maggi", 0.15, 4, "seasoning cubes"),
                r("salt", 0.05, 1, "tsp")
            ]
        ),
        BatchPotTemplate(
            id: "pot_egg_stew",
            kind: .stew,
            name: "Egg & Tomato Stew",
            ingredients: [
                r("eggs", 0.20, 6, "eggs"),
                r("tomatoes", 2.0, 2, "wraps"),
                r("ata_rodo", 1.0, 1, "wrap"),
                r("tomato_paste", 2.0, 2, "sachets"),
                r("onions", 1.0, 1, "wrap"),
                r("groundnut_oil", 0.20, 1, "quarter bottle"),
                r("curry", 0.15, 1, "tbsp"),
                r("thyme", 0.15, 1, "tbsp"),
                r("maggi", 0.12, 3, "seasoning cubes"),
                r("salt", 0.05, 1, "tsp")
            ]
        ),
        BatchPotTemplate(
            id: "pot_egusi_soup",
            kind: .soup,
            name: "Egusi Soup",
            ingredients: [
                r("egusi", 2.0, 2, "cups"),
                r("titus_fish", 1.0, 1, "piece"),
                r("ponmo", 1.0, 1, "wrap"),
                r("efo_leaf", 2.0, 2, "bunches"),
                r("palm_oil", 0.25, 1, "quarter bottle"),
                r("ata_rodo", 1.0, 1, "wrap"),
                r("onions", 1.0, 1, "wrap"),
                r("maggi", 0.15, 4, "seasoning cubes"),
                r("salt", 0.05, 1, "tsp")
            ]
        ),
        BatchPotTemplate(
            id: "pot_efo_riro",
            kind: .soup,
            name: "Efo Riro Soup",
            ingredients: [
                r("efo_leaf", 3.0, 3, "bunches"),
                r("dried_fish", 2.0, 2, "pieces"),
                r("ponmo", 1.0, 1, "wrap"),
                r("palm_oil", 0.25, 1, "quarter bottle"),
                r("tomatoes", 1.0, 1, "wrap"),
                r("ata_rodo", 1.0, 1, "wrap"),
                r("onions", 1.0, 1, "wrap"),
                r("maggi", 0.15, 4, "seasoning cubes"),
                r("salt", 0.05, 1, "tsp")
            ]
        ),
        BatchPotTemplate(
            id: "pot_okra_soup",
            kind: .soup,
            name: "Okra Soup",
            ingredients: [
                r("okra", 2.0, 2, "wraps"),
                r("titus_fish", 1.0, 1, "piece"),
                r("ponmo", 1.0, 1, "wrap"),
                r("palm_oil", 0.20, 1, "fifth bottle"),
                r("ata_rodo", 1.0, 1, "wrap"),
                r("onions", 1.0, 1, "wrap"),
                r("maggi", 0.12, 3, "seasoning cubes"),
                r("salt", 0.05, 1, "tsp")
            ]
        )
    ]

    private static func r(
        _ ingredientID: String,
        _ marketQty: Double,
        _ kitchenQty: Double,
        _ kitchenUnit: String,
        _ note: String? = nil
    ) -> RecipeItem {
        RecipeItem(
            ingredientID: ingredientID,
            marketQuantityPerServing: marketQty,
            kitchenQuantityPerServing: kitchenQty,
            kitchenUnit: kitchenUnit,
            kitchenNote: note
        )
    }
}

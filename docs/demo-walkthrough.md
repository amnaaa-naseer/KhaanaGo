# Demo walkthrough

Click through one order from the customer, the kitchen, the rider, and the admin, then the kitchen mini ERP, then the negative and irregular paths. Password for every account is `password12`.

Start the mock API first, then the four apps. Sign in again if you restart the API. Sessions live in memory and disappear on restart.

| App | Command | Address |
| --- | --- | --- |
| Mock API | `node server.js` from `services/mock-api` | http://127.0.0.1:8787 |
| Customer | `flutter run -d chrome --web-port=7357 --web-hostname=127.0.0.1` from `apps/customer_flutter` | the Chrome window Flutter opens |
| Vendor | `npm run dev` from `apps/vendor_portal` | http://localhost:5173 |
| Rider | `flutter run -d web-server --web-port=7358` from `apps/rider_flutter`, then open the printed URL | http://127.0.0.1:7358 |
| Admin | `npm run dev` from `apps/admin_portal` | http://localhost:5174 |

| Who | Account |
| --- | --- |
| Customer | `03001234567` |
| Kitchen owner | `owner@bakecharm.test` |
| Kitchen staff | `staff@bakecharm.test` |
| Rider, Hamza Ali | `03007654321` |
| Platform admin | `admin@khaanago.test` |

Use the new order number from step 8 everywhere below. Older orders may already be on the board.

## 1. Customer sign-in

1. Open the customer app. The first screen is Login.
2. In **Mobile or email**, enter `03001234567`.
3. In **Password**, enter `password12`.
4. Press **Continue**.

Expected: Home opens. The address line reads **F-11, Islamabad**. The bottom bar shows Home, Orders, Assistant, and Profile. There is no error banner.

## 2. Browse

1. Stay on Home. Find three kitchens: BakeCharm, Lazeez Karahi, and Margalla Grill.
2. Press the **Open now** chip, then press it again to clear it.
3. Press the **BakeCharm** card.

Expected: BakeCharm shows a rating, **40–55 min**, and a capacity chip (**Quiet**, **Busy**, or **Fully booked**) plus the next slot. Margalla Grill is not tappable and reads **Opens at 12:00 pm**. The menu is titled **BakeCharm**. **Chocolate fudge cake** is **Rs 1850**. **Walnut brownie** is grey and reads **Sold out**.

## 3. Customise

1. Tap **Chocolate fudge cake**.
2. Leave the quantity at **1**. Press **Add to cart**.
3. In **Instructions for the kitchen**, type `No nuts`.
4. Press **Save customization**.

Expected: the item screen shows **Rs 1850**, **Fragile · express only**, and **Allergens: Milk, egg, gluten**. The cart reads **1 × Chocolate fudge cake**, **No nuts**, **Food Rs 1850**, and **One kitchen per order: BakeCharm**.

## 4. Pick a slot

1. Press **Choose delivery**.
2. Leave **Express** selected (Rs 180). Pooled stays disabled.
3. Press **Choose a slot**.
4. Tap the first BakeCharm time that is not greyed out. Typical times are **6:30 PM**, **7:00 PM**, **7:30 PM**, and **8:30 PM**. Skip any row you cannot tap.
5. Press **Hold this slot**.

Expected: trying to select **Pooled** does nothing useful, and the row says **Not available for fragile items**. After the hold, the notice reads **Slot held for 5 minutes** and the payment screen opens. If the hold expired, go back, pick the slot again, and hold it again before paying.

## 5. Pay

1. Select **Cash on delivery**.
2. Press **Review order**.
3. Check the summary, then press **Place order**.

Expected: the review reads **1 × Chocolate fudge cake · BakeCharm**, the slot you held, **express**, **Cash on delivery**, **Food Rs 1850**, **Delivery Rs 180**, and **Total Rs 2030**. Place order opens live tracking. The large line is **Ready by** the slot time, with **pm** in lower case. The stepper highlights **Placed**. Expand **Order KG-…** and you see **1 × Chocolate fudge cake** and **Cash on delivery**.

## 6. Vendor receives it

1. Open http://localhost:5173.
2. Sign in as `owner@bakecharm.test` / `password12`.
3. Stay on **Live Orders**.

Expected: within about 3 seconds a card appears in **New** with an orange highlight that fades. The card shows the order number, **Just now**, a **Ref** thumbnail, **1 × Chocolate fudge cake**, **No nuts**, the slot, a **COD** badge, and **Accept**. The sidebar is Dashboard, Live Orders, Menu, Inventory (BOM/MRP), Capacity, Offers, Finance, Staff, and Settings. Dashboard opens the owner dashboard. Kitchen staff do not see it.

## 7. Move it to Preparing

1. On the new card, press **Accept**. You can instead drag the card onto **Preparing**.

Expected: the card leaves **New** and the button becomes **Mark ready**. Within about 3 seconds the customer tracking line is still **Ready by** the slot. **Accepted** has a time, and **Preparing** is the highlighted step.

## 8. Move it to Ready

1. Press **Mark ready**, or drag the card onto **Ready**.

Expected: the card is in **Ready** and the button is **Hand to rider**. The customer headline changes to **Ready now**, and **Ready** is the highlighted step.

Leave the card in **Ready**. Do not press **Hand to rider** yet. That button marks the order handed over without assigning Hamza, and the rider can no longer pick it up.

## 9. Rider alert

1. Open the rider app and sign in as `03007654321` / `password12`. Press **Continue**.
2. Stay on the rider home.

Expected: a ready alert for this order number, with a way to pick it up, without opening the hidden screen list.

## 10. Rider pickup

1. If the home screen shows the order, pick it up from there.
2. If it does not, long-press the screen title until the menu icon appears, open the screen list, and open **Head to pickup**. Press the orange **Update KG-…** button.

Expected: the order moves to **Handed to rider** on the vendor board. There is no second button on that column. The customer headline becomes **On the way**. A rider card shows **Hamza Ali**, **Motorbike**, and **Code** plus a 6-digit code. The stepper highlights **On the way**.

## 11. Deliver

1. On the customer tracking screen, read the 6-digit code on the rider card.
2. On the rider app, open **Delivery code entry** from the screen list if you are not already on a screen with **6-digit delivery code**.
3. Type that code into **6-digit delivery code** and press Enter.

Expected: the customer headline becomes **Delivered**, and **Delivered** is highlighted on the stepper. The orange **Track order** banner disappears. Do not press the orange **Update** button on the rider screen after pickup. That button tries to pick the order up again.

## 12. Invoice

1. On the vendor portal, press **Dashboard**.
2. Read the **Revenue** tile, then press **Finance**.

Expected: if this is the first delivered order, **Revenue** reads **Rs 2,030**. **Finance** opens **Finance dashboard** and shows the order count and the kitchen pace (**Busy** or **Full**). It does not list invoice rows. The delivered cash order is still recorded as **INV-** plus the order number, status **Pending – COD**, total **Rs 2,030**. The customer **Orders** tab lists the same order as **Delivered**.

## 13. Admin view

1. Open http://localhost:5174.
2. Sign in as `admin@khaanago.test` / `password12`.
3. In the left list, press **Live dashboard**.

Expected: the first screen after sign-in is **Admin sign-in**, not the dashboard. After you open **Live dashboard**, the live queue includes this order with status **delivered** and vendor **bakecharm**.

## 14. Kitchen "Hand to rider" before the rider

On a second order, repeat steps 1–8, then press **Hand to rider** while the card is in **Ready**, before the rider picks it up.

Expected: the rider can still accept that order, and the customer rider card shows **Hamza Ali**.

The figures in the ERP section are the starting demo data, before any new order. A delivered chocolate fudge cake changes stock, revenue, and kitchen pace as listed in step 22. Older orders already on the board change the counts.

## 15. Owner dashboard

1. On http://localhost:5173, sign in as `owner@bakecharm.test` / `password12` if you are not already signed in.
2. Press **Dashboard**.

Expected: tiles for **Orders today**, **New / pending**, **In preparation**, **Ready for pickup**, **Revenue** (**Rs 0** before any delivery), **Kitchen**, **Low stock**, and **Pending custom orders**. **Kitchen** reads **Busy**. The pace line reads **9 of 12 orders this hour**, because the starting intake is 72%. **Needs attention** lists **Cream: 2 L at or below reorder 3**, a **Closed** badge for **Margalla Grill · opens 12:00**, a **Full** badge for **7:30 PM is not bookable**, and an **Open** badge for **C-12 Late delivery**. Recent orders is empty until step 5 has been done.

## 16. Menu

1. Press **Menu**.

Expected: the heading is **Menu list**. The table includes **Chocolate fudge cake** **Rs 1,850**, **Walnut brownie** **Rs 450**, and **Chicken karahi** **Rs 1,450**. The brownie stays listed here even though customers see it as sold out. Karahi belongs to Lazeez, and this list is not limited to BakeCharm. Pressing **Save Menu list** shows **Saved.** and does not remove the sold-out item.

## 17. Inventory, bill of materials, and material plan

1. Press **Inventory (BOM/MRP)**.

Expected: the heading is **Material requirements planner**. **Stock** shows **Flour 8 kg** reorder **5 kg**, **Cream 2 L** reorder **3 L**, and **Eggs 24 pcs** reorder **12 pcs**. **Bill of materials** for one cake is **Flour 0.4 kg**, **Cream 0.2 L**, and **Eggs 3 pcs**. **Material plan** reads **Flour: 8 kg on hand, enough for 20 cakes**, **Cream: 2 L on hand, enough for 10 cakes**, and **Eggs: 24 pcs on hand, enough for 8 cakes**. Cream is the limiting ingredient and is already under its reorder level.

## 18. Capacity

1. Press **Capacity**.

Expected: the heading is **Live utilisation**, with one field for the capacity meter, current load, remaining capacity, and upcoming slot occupancy. Press **Save Live utilisation**. The notice reads **Saved.** The dashboard meter does not move. The live pace stays on **Dashboard**. Starting slots for BakeCharm are **6:30 PM** bookable, **7:00 PM** bookable, **7:30 PM** full, and **8:30 PM** bookable.

## 19. Offers

1. Press **Offers**.

Expected: the heading is **Offers list**. One row reads **Weekday cake**, **Active**, **10% off before 5 pm**. There is no expired or scheduled offer in the starting data.

## 20. Staff and settings

1. Press **Staff**.
2. Then press **Settings**.

Expected: **Staff list** shows **BakeCharm owner** / **Owner** and **Kitchen staff** / **Kitchen**. **Business profile** shows **BakeCharm**, **Bakery · F-11 Markaz, Islamabad**, and **Open for orders**.

## 21. Kitchen staff cannot open the ERP

1. Press **Sign out**.
2. Sign in as `staff@bakecharm.test` / `password12`.

Expected: the only module in the sidebar is **Live Orders**, plus **Sign out**. Dashboard, Menu, Inventory, Capacity, Offers, Finance, Staff, and Settings are absent. The board still shows BakeCharm orders.

3. Press **Sign out** and sign back in as the owner before the next step.

## 22. After one delivered cake

Do this after step 11, on the owner account.

1. Press **Dashboard**.
2. Press **Inventory (BOM/MRP)**.

Expected: **Revenue** is **Rs 2,030** when this cake is the only delivered order. Commission on the food amount is **Rs 278** (15% of **Rs 1,850**) and is stored with the invoice, not shown on this dashboard. Intake rises by 8 points, from **72%** to **80%**, so **Kitchen** stays **Busy** and the pace line reads **10 of 12 orders this hour**. Stock is **Flour 7.6 kg** (19 cakes), **Cream 1.8 L** (9 cakes), and **Eggs 21 pcs** (7 cakes). Cream remains under the reorder level of **3 L**. A second delivered cake would push intake to **88%** and the kitchen tile to **Full**.

## 23. Negative and irregular paths

Run these as a separate pass. Each one should stop at the expected message. None of them should create a delivered order.

### Empty sign-in

1. On the customer app, the vendor portal, or the admin portal, leave **Mobile or email** / **Email or mobile** and **Password** blank.
2. Press **Continue** or **Sign in**.

Expected: **Enter your mobile or email and a password.** The screen does not open.

### Password too short

1. Enter a real account, for example `owner@bakecharm.test`.
2. Enter `short` as the password.
3. Submit.

Expected: **Password must be 8 to 128 characters. This check is provisional and awaiting review.**

### Wrong password

1. Enter `03001234567` and password `password`.
2. Submit.

Expected: **Those details do not match an account.**

### Wrong portal

1. On http://localhost:5173, sign in as `admin@khaanago.test` / `password12`.
2. On http://localhost:5174, sign in as `owner@bakecharm.test` / `password12`.
3. On either portal, sign in as `03001234567` / `password12`.

Expected: the admin account on the vendor portal says **This account is for the platform admin portal.** The owner account on the admin portal says **This account is for the vendor portal** and links to http://localhost:5173. A customer or rider account on either portal also says **This account is for the platform admin portal.** Press **Use a different account** to return to sign-in.

### Sold out and closed kitchen

1. As the customer, open Home.
2. Try to open **Walnut brownie**.
3. Try to open **Margalla Grill**.

Expected: the brownie is grey and reads **Sold out**. Margalla Grill is not tappable and reads **Opens at 12:00 pm**. Neither can be added to the cart.

### Fragile item cannot be pooled

1. Add **Chocolate fudge cake** and open **Choose delivery**.
2. Press **Pooled**.

Expected: the row says **Not available for fragile items**. Express stays selected at **Rs 180**.

### Full slot

1. Continue to **Choose a slot**.
2. Press **7:30 PM**.

Expected: that row is grey and cannot be held. **6:30 PM**, **7:00 PM**, and **8:30 PM** can. The starting **7:30 PM** slot is 9 of 10, which the kitchen treats as **Full**.

### Hold left too long

1. Hold a bookable slot, reach **Review order**, and wait until the 5-minute hold has passed.
2. Press **Place order**.

Expected: the order is not placed. The message says the slot hold expired. Go back, hold a slot again, and pay before the five minutes end. Restarting the mock API also drops the in-memory sign-in, so sign in again. Orders already saved stay on the board.

### Wrong delivery code

1. Complete steps 1–10 so the order is **On the way** and the customer card shows a 6-digit code.
2. On the rider app, enter `000000` in **6-digit delivery code** and press Enter.

Expected: **That code does not match. The delivery stays incomplete.** The customer headline stays **On the way**. Enter the code from the customer card and the order becomes **Delivered**.

### Update after pickup

1. After the rider has picked the order up, press the orange **Update** button on the rider screen.

Expected: that button tries to pick the order up again. It does not deliver it. Use **6-digit delivery code** instead.

### Staff and a second kitchen

1. Sign in to the vendor portal as `staff@bakecharm.test`.
2. Look for **Finance** or **Inventory (BOM/MRP)**.

Expected: those links are not in the sidebar. Staff stay on **Live Orders**.

The owner **Menu** still lists **Chicken karahi** from Lazeez and the sold-out brownie. A customer cart cannot mix BakeCharm with Lazeez, and the customer cannot buy the brownie.

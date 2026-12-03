# Demo walkthrough

This is the full evaluation script. Do the flows in order. Each flow names the epic it demonstrates, the screens you open, and what must appear. Password for every account is `password12`.

The mid evaluation asks four things. This script is how you show them.

| Question | What you show |
| --- | --- |
| Do the epics and user stories capture the stakeholder needs? | Say who the flow is for before you click. The flows below are the 22 epics. |
| Are the acceptance criteria and test cases clear and traceable? | The irregular steps are the visible half of the criteria: empty sign-in, sold out, full slot, expired hold, wrong code, staff blocked. |
| Does the UI match the user stories? | Stay on the screen that belongs to the story. A catalog screen shows its title and fields. Do not call that a finished interaction. |
| Is the traceability matrix complete? | If asked, open Chapter 2, Table 2-395, read one row (epic, user story, test case, UI), then show that screen. The UI column is coverage. It is not a passed test. |

Say these limits if you are asked. Payment, maps, nutrition lookup, kitchen sound, and the assistant reply are simulated. Password storage, a single slot reservation under two customers, a payment-gateway callback, and an audit record that cannot be edited are not proved by the screen. Numbers such as the 8-character password and the 5-minute hold are interface parameters. The rupee rate for waiting time is not decided, so no screen shows one. Of the 189 designs, the shared-order path is the interaction you click through. The other designs are opened from a screen list or a sidebar and are not a visual sign-off.

Start the mock API first, then the four apps. Sign in again if you restart the API. Sessions live in memory and disappear on restart. Orders already saved stay on the board.

Reset the demo data before Flow 1, from a second terminal, while the API is running:

```powershell
Invoke-RestMethod -Method Post http://127.0.0.1:8787/v1/demo/reset
```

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

Use the new order number from Flow 1 everywhere after that. Older orders may already be on the board if you skipped the reset.

## How to open a screen that is not on the main bar

On the customer app and the rider app, long-press the screen title until the menu icon appears. Press that icon. Search by the screen title. Design IDs are not shown in the product.

On the vendor portal and the admin portal, long-press the page title for about a second. On Live Orders, long-press the heading **Live kitchen board**. A **Screen list** button appears at the top right. Press it, search by the screen title, and press the title. The left sidebar stays the short path for the main modules. Design IDs are not shown.

A catalog screen shows its title and the fields named for that screen. **Save** shows **Saved.** It does not move the Flow 1 order or a commission rule. Stock intake, wastage, the recipe quantities, a new expense, a recorded payment, and a new offer do change the books. Those steps are in Flow 7.

## Order of the demo

1. Flow 1. One order across the customer, the kitchen, the rider, and the admin.
2. Flow 2. The kitchen mini ERP, on the same order.
3. Flow 3. The rest of the customer flows, from the bottom bar and the screen list.
4. Flow 4. The rest of the rider flows.
5. Flow 5. Platform administration.
6. Flow 6. Negative and irregular paths, as a separate pass. None of these should create a second delivered order.
7. Flow 7. Every remaining interface, one epic at a time. Do this after Flow 1 so the delivered order is on the board.

## Flow 1. One order across all four roles

Epics: E1 sign-in, E2 and E3 discovery, E4 customization, E5 slots, E14 delivery type, E3 and E10 payment, E7 kitchen board, E13 rider fulfilment, E17 tracking, E20 admin monitor.

### 1. Customer sign-in

1. Open the customer app. The first screen is Login.
2. In **Mobile or email**, enter `03001234567`.
3. In **Password**, enter `password12`.
4. Press **Continue**.

Expected: Home opens. The address line reads **F-11, Islamabad**. The bottom bar shows Home, Orders, Assistant, and Profile. There is no error banner.

### 2. Browse

1. Stay on Home. Find three kitchens: BakeCharm, Lazeez Karahi, and Margalla Grill.
2. Press the **Open now** chip, then press it again to clear it.
3. Press the **BakeCharm** card.

Expected: BakeCharm shows a rating, **40–55 min**, and a capacity chip (**Quiet**, **Busy**, or **Fully booked**) plus the next slot. Margalla Grill is not tappable and reads **Opens at 12:00 pm**. The menu screen is **Vendor menu**, titled **BakeCharm**. **Chocolate fudge cake** is **Rs 1850**. **Walnut brownie** is grey and reads **Sold out**.

### 3. Customise

1. Tap **Chocolate fudge cake**.
2. Leave the quantity at **1**. Press **Add to cart**.
3. In **Instructions for the kitchen**, type `No nuts`.
4. Press **Save customization**.

Expected: the item screen is **Item detail** and shows **Rs 1850**, **Fragile · express only**, and **Allergens: Milk, egg, gluten**. The instructions screen is **Customization builder**. The cart is **Cart** and reads **1 × Chocolate fudge cake**, **No nuts**, **Food Rs 1850**, and **One kitchen per order: BakeCharm**.

### 4. Pick a slot

1. Press **Choose delivery**.
2. Leave **Express** selected (Rs 180). Pooled stays disabled.
3. Press **Choose a slot**.
4. Tap the first BakeCharm time that is not greyed out. Typical times are **6:30 PM**, **7:00 PM**, **7:30 PM**, and **8:30 PM**. Skip any row you cannot tap.
5. Press **Hold this slot**.

Expected: the delivery screen is **Delivery type**. Trying to select **Pooled** does nothing useful, and the row says **Not available for fragile items**. The times are **Slot selector**. After the hold, the notice reads **Slot held for 5 minutes** and the payment screen opens. If the hold expired, go back, pick the slot again, and hold it again before paying.

### 5. Pay

1. Select **Cash on delivery**. Leave cash selected for this first order, or follow **5b** below to test **Card**, **JazzCash**, or **Easypaisa**.
2. Press **Review order**.
3. Check the summary, then press **Place order**.

Expected: the method screen is **Payment method**. The review reads **1 × Chocolate fudge cake · BakeCharm**, the slot you held, **express**, **Cash on delivery**, **Food Rs 1850**, **Delivery Rs 180**, and **Total Rs 2030**. Place order opens **Live tracking**. The large line is **Ready by** the slot time, with **pm** in lower case. The stepper highlights **Placed**. Expand **Order KG-…** and you see **1 × Chocolate fudge cake** and **Cash on delivery**.

### 5b. Choosing a different payment method (Card, JazzCash, or Easypaisa)

1. On **Payment method**, select **Card**, **JazzCash**, or **Easypaisa** instead of **Cash on delivery**.
2. Press **Continue to payment**. That opens **Payment gateway handoff**.
3. Fill in the payment details:
   - For **Card**: enter **Cardholder name** (e.g. `Ayesha Khan`), **Card number** (13–19 digits, e.g. `4242 4242 4242 4242`), **Expiry (MM/YY)** (e.g. `12/28`), and **CVV** (e.g. `123`).
   - For **JazzCash** or **Easypaisa**: enter a valid mobile number (e.g. `03001234567`).
4. Press **Pay Rs 2030**.
5. Once confirmation appears, press **Review order**, then press **Place order**.

Expected: pressing **Pay Rs 2030** shows **Processing [method] payment...**, then **Payment successful** with **Method**, **Reference** (`TXN-…`), **Amount paid**, and **Status: Successful**. On **Review order**, a green confirmation line reads **Paid via [method] (…) · TXN-…** before placing the order.

### 6. Vendor receives it

1. Open http://localhost:5173.
2. On the vendor portal, sign in as `owner@bakecharm.test` / `password12`. The heading before you are signed in is **Vendor portal**. The inventory name of that page is **Vendor sign-in**.
3. Stay on **Live Orders**.

Expected: within about 3 seconds a card appears in **New** with an orange highlight that fades. The card shows the order number, **Just now**, a **Ref** thumbnail, **1 × Chocolate fudge cake**, **No nuts**, the slot, a **COD** badge, and **Accept**. The sidebar is Dashboard, Live Orders, Menu, Inventory (BOM/MRP), Capacity, Offers, Finance, Staff, and Settings.

### 7. Move it to Preparing

1. On the new card, press **Accept**. You can instead drag the card onto **Preparing**.

Expected: the card leaves **New** and the button becomes **Mark ready**. Within about 3 seconds the customer tracking line is still **Ready by** the slot. **Accepted** has a time, and **Preparing** is the highlighted step.

### 8. Move it to Ready

1. Press **Mark ready**, or drag the card onto **Ready**.

Expected: the card is in **Ready** and the button is **Hand to rider**. The customer headline changes to **Ready now**, and **Ready** is the highlighted step.

Leave the card in **Ready**. Do not press **Hand to rider** yet. That button marks the order handed over without assigning Hamza, and the rider can no longer pick it up.

### 9. Rider alert

1. Open the rider app and sign in as `03007654321` / `password12`. Press **Continue**.
2. Stay on the rider home.

Expected: the home screen is **Home: offline and online**. A ready alert for this order number appears, with a way to pick it up, without opening the hidden screen list. The bottom bar is Home, Deliveries, Earnings, Ratings, and Profile.

### 10. Rider pickup

1. If the home screen shows the order, pick it up from there.
2. If it does not, long-press the screen title until the menu icon appears, open the screen list, and open **Head to pickup**. Press the orange **Update KG-…** button.

Expected: the order moves to **Handed to rider** on the vendor board. There is no second button on that column. The customer headline becomes **On the way**. A rider card shows **Hamza Ali**, **Motorbike**, and **Code** plus a 6-digit code. The stepper highlights **On the way**.

### 11. Deliver

1. On the customer tracking screen, read the 6-digit code on the rider card.
2. On the rider app, open **Delivery code entry** from the screen list if you are not already on a screen with **6-digit delivery code**.
3. Type that code into **6-digit delivery code** and press Enter.

Expected: the customer headline becomes **Delivered**, and **Delivered** is highlighted on the stepper. The orange **Track order** banner disappears. Do not press the orange **Update** button on the rider screen after pickup. That button tries to pick the order up again.

### 12. Invoice and customer history

1. On the vendor portal, press **Dashboard**.
2. Read the **Revenue** tile, then press **Finance**.
3. On the customer app, press **Orders**.

Expected: if this is the first delivered order, **Revenue** reads **Rs 2,030**. **Finance** opens **Finance dashboard** and shows **Revenue Rs 2,030**, **Commission Rs 278**, **Expenses Rs 1,200**, and **Left Rs 552**. It does not list invoice rows. The delivered cash order is still recorded as **INV-** plus the order number, status **Pending – COD**, total **Rs 2,030**. The customer **Orders** tab lists the same order as **Delivered**.

### 12b. Customer rates and reviews the rider

1. On the customer app, stay on **Orders** and tap the **Delivered** order (e.g. `KG-1042` or the order just delivered).
2. In the rider detail card (showing **Hamza Ali**, **Motorbike**, and **Code …**), find **Rate your rider**.
3. Tap a star rating (1 to 5 stars, e.g. 5 stars).
4. In the text field with placeholder **Leave a review**, type a review (e.g. `Super polite and right on time`).
5. Press **Submit review**.

Expected: the rider card displays **Thanks! Saved 5 ★ review for Hamza Ali.** and the button changes to **Update review**. Pressing **Submit review** without selecting a star shows **Please select a star rating.**

### 12c. Rider opens Ratings and sees live updates

1. On the rider app (`http://127.0.0.1:7358`), tap **Ratings** in the bottom bar (or open **Profile** → **My ratings**).
2. If you want to verify real-time updates, keep the rider app open on **Ratings** while the customer submits or updates a review in **12b**.

Expected: **My ratings** opens with **Rider rating overview** (average rating, star icons, **Based on N customer ratings**, **Average**, **Total ratings**, and **5-star trips**) and **Recent comments** showing the customer name, order ID, star badge, date, and review text. The **Ratings** tab polls every 2 seconds and updates automatically when a customer adds or edits a rating and review (you can also press **Refresh ratings**).

### 13. Admin view

1. Open http://localhost:5174.
2. Sign in as `admin@khaanago.test` / `password12`.
3. In the left list, press **Overview**. That opens **Live dashboard**.

Expected: the first screen after a signed-out visit is **Admin sign-in**, not the dashboard. After you open **Live dashboard**, the live queue includes this order with status **delivered** and vendor **bakecharm**. Delayed orders stay at 0 unless an order is actually marked delayed.

### 14. Kitchen "Hand to rider" before the rider

On a second order, repeat steps 1–8, then press **Hand to rider** while the card is in **Ready**, before the rider picks it up.

Expected: the rider can still accept that order, and the customer rider card shows **Hamza Ali**.

Skip this second order if you are short of time. Flow 6 does not need it.

## Flow 2. Kitchen mini ERP

Epics: E1 owner and staff access, E2 menu and business profile, E5 capacity, E9 stock, bill of materials and material plan, E11 offers, E12 revenue. Do this on the owner account after Flow 1. The figures in steps 15–20 are the starting demo data, before a new delivery changes them. Step 22 is the same screens after the cake in Flow 1 has been delivered.

Recipes (E8), wastage, purchasing, invoice detail, voice commands, and the owner audit log are specified in Section 2.4. They are not items in this sidebar. If you are asked, name the story and say the running portal does not put that page in the menu. Staff are still blocked from finance and recipes.

### 15. Owner dashboard

1. On http://localhost:5173, sign in as `owner@bakecharm.test` / `password12` if you are not already signed in.
2. Press **Dashboard**.

Expected: tiles for **Orders today**, **New / pending**, **In preparation**, **Ready for pickup**, **Revenue** (**Rs 0** before any delivery), **Kitchen**, **Low stock**, and **Pending custom orders**. **Kitchen** reads **Busy**. The pace line reads **9 of 12 orders this hour**, because the starting intake is 72%. **Needs attention** lists **Cream: 2 L at or below reorder 3**, a **Closed** badge for **Margalla Grill · opens 12:00**, a **Full** badge for **7:30 PM is not bookable**, and an **Open** badge for **C-12 Late delivery**. Recent orders is empty until Flow 1 step 5 has been done.

### 16. Menu

1. Press **Menu**.

Expected: the heading is **Menu list**. The table includes **Chocolate fudge cake** **Rs 1,850**, **Walnut brownie** **Rs 450**, and **Chicken karahi** **Rs 1,450**. The brownie stays listed here even though customers see it as sold out. Karahi belongs to Lazeez, and this list is not limited to BakeCharm. Pressing **Save Menu list** shows **Saved.** and does not remove the sold-out item.

### 17. Inventory, bill of materials, and material plan

1. Press **Inventory (BOM/MRP)**.

Expected: the heading is **Material requirements planner**. **Stock** shows **Flour 8 kg** reorder **5 kg**, **Cream 2 L** reorder **3 L**, and **Eggs 24 pcs** reorder **12 pcs**. **Bill of materials** for one cake is **Flour 0.4 kg**, **Cream 0.2 L**, and **Eggs 3 pcs**. **Material plan** reads **Flour: 8 kg on hand, enough for 20 cakes**, **Cream: 2 L on hand, enough for 10 cakes**, and **Eggs: 24 pcs on hand, enough for 8 cakes**. Cream is the limiting ingredient and is already under its reorder level.

### 18. Capacity

1. Press **Capacity**.

Expected: the heading is **Live utilisation**, with one field for the capacity meter, current load, remaining capacity, and upcoming slot occupancy. Press **Save Live utilisation**. The notice reads **Saved.** The dashboard meter does not move. The live pace stays on **Dashboard**. Starting slots for BakeCharm are **6:30 PM** bookable, **7:00 PM** bookable, **7:30 PM** full, and **8:30 PM** bookable.

### 19. Offers

1. Press **Offers**.

Expected: the heading is **Offers list**. One row reads **Weekday cake**, **Active**, **10% off before 5 pm**. There is no expired or scheduled offer in the starting data.

### 20. Staff and settings

1. Press **Staff**.
2. Then press **Settings**.

Expected: **Staff list** shows **BakeCharm owner** / **Owner** and **Kitchen staff** / **Kitchen**. **Business profile** shows **BakeCharm**, **Bakery · F-11 Markaz, Islamabad**, and **Open for orders**.

### 21. Kitchen staff cannot open the ERP

1. Press **Sign out**.
2. Sign in as `staff@bakecharm.test` / `password12`.

Expected: the only module in the sidebar is **Live Orders**, plus **Sign out**. Dashboard, Menu, Inventory, Capacity, Offers, Finance, Staff, and Settings are absent. The board still shows BakeCharm orders.

3. Press **Sign out** and sign back in as the owner before the next step.

### 22. After one delivered cake

Do this after Flow 1 step 11, on the owner account.

1. Press **Dashboard**.
2. Press **Inventory (BOM/MRP)**.

Expected: **Revenue** is **Rs 2,030** when this cake is the only delivered order. Commission on the food amount is **Rs 278** (15% of **Rs 1,850**) and is stored with the invoice, not shown on this dashboard. Intake rises by 8 points, from **72%** to **80%**, so **Kitchen** stays **Busy** and the pace line reads **10 of 12 orders this hour**. Stock is **Flour 7.6 kg** (19 cakes), **Cream 1.8 L** (9 cakes), and **Eggs 21 pcs** (7 cakes). Cream remains under the reorder level of **3 L**. A second delivered cake would push intake to **88%** and the kitchen tile to **Full**.

## Flow 3. The rest of the customer journey

Epics: E1 account and addresses, E3 search, E4 reference image and revised quote, E6 delay explanation, E10 cancel and failed payment, E11 voucher, E16 corrected pin, E17 history and notifications, E18 rating and complaint, E19 assistant, E22 shared failure states.

Do this after Flow 1 so **Orders** has the delivered cake. Open anything that is not a bottom-bar tab from the screen list.

### Bottom bar

1. Press **Orders**. Expected: the delivered order is listed. Tap the delivered order to open its tracking screen, view the rider card (**Hamza Ali**, **Motorbike**, **Code …**), select stars, enter text in **Leave a review**, and press **Submit review** (or **Update review**).
2. Press **Assistant**. The screen is **Assistant chat**. Type anything and press **Send**. Expected: the reply is **I can open your latest order or the kitchen board.** Say that this reply is scripted. No model is claimed.
3. Press **Profile**. Expected: the heading is **Profile**, with fields for name, mobile, and email. **Save** shows **Saved.** It does not by itself change the number used for rider contact.

### Screen list, in this order

Search for the title, read the heading, and say the one line. Then go back. Do not press through a second checkout.

| Title | Say this |
| --- | --- |
| Registration | A new customer enters name, mobile, email, and a password that meets the strength rule. A duplicate mobile or email is rejected. |
| Verification code | No session exists until the code is accepted. A wrong, expired, or reused code stays unverified. |
| Reset password: request | The customer asks for a code on the registered email or mobile. |
| Reset password: code and new password | The new password uses the same strength rule. The old password then fails. |
| Location permission | The app explains why it needs location before the system prompt. |
| Notification permission | The app explains why order updates matter before the system prompt. |
| Edit profile | Name and mobile can be edited. The new mobile is the one used for notifications. |
| Saved addresses | Several addresses can be stored, with one marked for checkout. |
| Add or edit address | The address has a map pin. Maps in this demo are simulated: the screen keeps a readable address. |
| Delete address confirmation | Deleting asks for confirmation. A deleted address is not used for a later fee. |
| Search results | A search with no match shows an empty state, not another kitchen's menu. |
| Filter sheet | Cuisine, dietary tags, and open-now can be combined. |
| Vendor info and reviews | Hours, address, and rating sit off the ordering menu. |
| Reference image and instructions | A note has a length limit. Only JPG or PNG up to 5 MB is accepted. Both limits are interface parameters. |
| Revised quote approval | A changed custom order waits for the customer to approve or cancel. |
| Different-restaurant dialog | A second kitchen asks whether to keep the cart or start a new one. |
| Voucher and offers sheet | An eligible offer is shown on its own line. An expired code is rejected and the total stays the same. |
| Payment gateway handoff | JazzCash, Easypaisa, and card leave this app for the provider page. That page is not part of KhaanaGo. |
| Payment failed | A declined payment does not place the order. The customer can try again or choose another method. |
| Order placed | The order number, slot, and estimate are shown, with a way back to tracking. |
| Delay explanation | A late order says why, including weather when that is the reason. The arrival window is an estimate, not a guarantee. |
| Confirm corrected drop-off pin | The customer confirms or adjusts a pin the rider proposed. |
| Cancel order | Cancel is offered before preparation, with the reason and what is refunded. |
| Notification centre | Updates for the order are listed newest first. |
| Order detail and invoice | The bill, payment status, and the same items as the kitchen ticket. |
| Reorder summary | Reorder keeps the options and uses current prices. A sold-out line is skipped and named. |
| Rating | Restaurant, item, and rider are rated separately. |
| Complaint form | The customer files a problem against the order. |
| Complaint status | The same complaint can be followed later. |
| Voice order | Voice is an input on top of the same order rules, not a second menu. |
| App launch | The logo shows while the app decides. A saved session opens Home. No session opens Login. |
| Slot taken dialog | The message is that the slot was just taken, with the nearest free times. Two people booking one slot at the same moment is a server check. This screen is the message the second person sees. |
| Slot released dialog | The hold ended. The customer goes back to the slot list. The place is free again. |
| Responsive web layouts | Narrow the browser below 600 px. Home, Orders, Assistant, and Profile stay reachable. Widen it again before the next step. |
| Offline banner and pending-sync badge | An action taken offline stays Pending. It is not shown as confirmed. |
| Sync conflict message | After reconnect, the screen says what changed and which version was kept. |
| Something went wrong | A plain reason and **Try again**. No technical code. |
| Page not found (web) | An unknown address offers a way back to Home. |

## Flow 4. The rest of the rider journey

Epics: E1 rider registration and profile, E13 dispatch and navigation, E14 pooling, E15 tariff and earnings, E16 safety and low-bandwidth, E18 rider rating, E19 rider assistant.

### Bottom bar, after Flow 1

1. **Home** is **Home: offline and online**, the online screen and the ready alert.
2. Press **Deliveries**. Expected: if the order is still out for delivery, this is **Head to pickup** and shows the order. If it is already delivered, the screen says there is no active delivery, with **Refresh deliveries**.
3. Press **Earnings**. Expected: the heading is **Shift summary**. It shows deliveries and earnings for what this rider has completed. A waiting-fee rate is not shown, because that rate is not decided.
4. Press **Ratings**. Expected: the heading is **My ratings**, showing **Rider rating overview** (average rating, total ratings, 5-star trips) and **Recent comments** with customer reviews. It updates automatically every 2 seconds when a customer submits or updates a review, and includes **Refresh ratings**.
5. Press **Profile**. Expected: the heading is **Rider profile**, with fields for details, vehicle type, and document status, plus links to **Delivery history**, **My ratings**, and **Settings**.

### Screen list, in this order

| Title | Say this |
| --- | --- |
| Registration 1: personal details | A rider account starts here and is not assignable yet. |
| Registration 2: vehicle and phone | Vehicle type is motorbike, car, or van. Only a matching vehicle is offered a vendor's preferred transport. |
| Registration 3: documents | Required documents are part of the application. An incomplete application shows field errors. |
| Pending verification | The profile stays Pending until an administrator approves it. |
| Application rejected or more information needed | A rejected or incomplete application cannot receive dispatches. |
| Verification code | The same verification rule as the customer: no session before a valid code. |
| Reset password | The rider sets a new password with the same strength rule. |
| Location permission | Location is requested before offers that depend on it. |
| Notification and sound permission | Pickup alerts need notification permission. |
| Outside service area | An online rider outside the area does not get offers. |
| Delivery offer | An offer arrives only when the kitchen has marked the order ready. |
| Pooled trip offer | A pooled offer is a separate trip, with its own accept. |
| Offer expired | An offer that is not accepted in time disappears. |
| Order ready alert | The rider is told when the kitchen marks the order ready, so waiting at the counter is not the plan. |
| At the store | Waiting time at the vendor is tracked. The first 8 minutes are not charged. |
| Pickup handover | The rider confirms the parcels before leaving. |
| Pooled parcels and labels | Pooled stops show which parcel is which. |
| Second pickup hold | The second pickup waits at most 5 minutes, then the rider continues. |
| Head to drop-off | The drop-off shows the address. The map in this demo is a stand-in. |
| Out-of-sequence prompt | A pooled drop done out of order asks before it continues. |
| Collect cash | Cash on delivery is collected against the same order. |
| Delivered | The trip closes only after the code matches. |
| Quick messages | Preset messages, so the rider does not type while moving. |
| Request corrected pin | The rider can ask the customer to confirm a pin. |
| Voice check-in | A hands-free check-in. A late check-in inside 2 minutes is marked late. |
| Rider voice assistant | The same scripted assistant, for rider tasks. |
| Report a problem | The rider files a problem without leaving the trip flow. |
| Shift earnings invoice | Earnings for the shift, separate from the customer invoice. |
| Delivery earnings detail | One trip broken into base, distance, and any surcharge that is configured. |
| Delivery history | Past trips stay after the shift. |
| My ratings | The rider sees ratings separately from the restaurant rating. |
| Settings | Sign-out and the links below. |
| Navigation preference | In-app map or an external maps app. |
| Display and alerts | Larger type and a high-contrast trip screen. |
| Data saver | Fewer map tiles when the connection is poor. |
| Tariff settings | Base fee and per-kilometre rate. The rider can see the parts of the fare. |
| App launch | The rider logo shows, then Sign in if there is no session. |

## Flow 5. Platform administration

Epics: E6 buffer rules, E14 partner fleets, E18 rating review, E19 assistant permissions, E20 governance, E21 audit.

Stay signed in as `admin@khaanago.test`. The sidebar groups are the demo. Press the group name to open the first page and reveal sub-pages. Press a sub-page to open it. On every page except **Live dashboard**, the heading is the page title, **Save** shows **Saved.**, and the live order is not edited by that button.

| Group | Open these titles | Say this |
| --- | --- | --- |
| Overview | Live dashboard | Active orders, delayed orders, riders online, and the kitchen pace. The delivered cake is in the live queue as **delivered** / **bakecharm**. |
| Vendors | Vendor application review, then Verification queue | A vendor is not listed for customers until an administrator approves the application. |
| Riders and fleets | Rider verification review, Partner fleets, Fleet partner review, Partner details and status log | Riders and partner fleets have their own review. An unapproved rider is not offered orders. |
| Orders | Reports | Platform reports sit next to the live queue. This page does not replace the kitchen board. |
| Finance | Commission settings | Commission is a platform rule. The 15% on the cake is the demo figure stored with the invoice. Changing it is not part of this click. |
| Operations | Buffer rules, then Assistant scope and permissions | Weather, Ramadan, and peak buffers are administrator rules. The assistant is not allowed to cross a role's permissions. |
| Complaints and ratings | Complaints queue, Complaint detail, Rating review | A customer complaint and a rating can be reviewed without opening a recipe. |
| Audit log | Audit investigation | Sensitive actions are listed against a person and a time. The screen does not prove that a past row cannot be edited. |
| Users | Users, then User detail | An administrator can open an account. Suspension is a separate confirmation, not this Save button. |

Then open these from **Screen list**. They are not a first click in the sidebar.

| Title | Say this |
| --- | --- |
| Decision dialog | Approve, reject, or ask for more information. The reason is kept with the decision. |
| Create or edit buffer rule | A weather, Ramadan, or peak rule has a window and an extra number of minutes. |
| Suspend user | Suspension asks for confirmation. The account cannot sign in. Past orders stay. |
| Resolve complaint | Closing a complaint records the outcome the customer can see on Complaint status. |
| Safety escalations | A missed voice or IVR check-in is listed here for an administrator. |
| Export audit log | The export is a copy of the investigation view. It does not prove a past row cannot be edited. |
| Responsive admin layouts | Narrow the browser. The sidebar collapses behind the menu button. Widen it again afterwards. |

Shared admin states, from the customer screen list if you are asked about failures: **Something went wrong**, **Page not found (web)**, **Offline banner and pending-sync badge**, and **Sync conflict message**. Say the same sentences as in Flow 3.

## Flow 6. Negative and irregular paths

Run these as a separate pass. Each one should stop at the expected message. None of them should create a delivered order. These are the acceptance-criteria states an examiner can see. Where the note says the rest is a server check, say that and do not claim the screen proved it.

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

Expected: **Those details do not match an account.** Five wrong vendor passwords lock the account in the requirement. This demo shows the mismatch message. It does not by itself prove the lockout counter.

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

Expected: the order is not placed. The message says the slot hold expired. Go back, hold a slot again, and pay before the five minutes end. Restarting the mock API also drops the in-memory sign-in, so sign in again.

### Wrong delivery code

1. Complete Flow 1 steps 1–10 so the order is **On the way** and the customer card shows a 6-digit code.
2. On the rider app, enter `000000` in **6-digit delivery code** and press Enter.

Expected: **That code does not match. The delivery stays incomplete.** The customer headline stays **On the way**. Enter the code from the customer card and the order becomes **Delivered**.

### Update after pickup

1. After the rider has picked the order up, press the orange **Update** button on the rider screen.

Expected: that button tries to pick the order up again. It does not deliver it. Use **6-digit delivery code** instead.

### Staff blocked from finance and recipes

1. Sign in to the vendor portal as `staff@bakecharm.test`.
2. Look for **Finance** or **Inventory (BOM/MRP)** in the sidebar.
3. Long-press the Live Orders heading, press **Screen list**, and open **Recipe list**, then **Finance dashboard**.

Expected: Finance and Inventory are not in the sidebar. Staff stay on **Live Orders** until you open a hidden screen. **Recipe list** and **Finance dashboard** then say **You do not have access to this page.** Press **Back to kitchen board**. Sign out and sign back in as the owner before Flow 7.

### Two kitchens and a sold-out line

The owner **Menu** still lists **Chicken karahi** from Lazeez and the sold-out brownie. A customer cart cannot mix BakeCharm with Lazeez, and the customer cannot buy the brownie.

### Failed card, JazzCash, or Easypaisa payment

1. On **Payment method**, choose **Card**, **JazzCash**, or **Easypaisa** and press **Continue to payment**.
2. On **Payment gateway handoff**, enter valid details, or turn on **Simulate unsuccessful payment** (or use a card/mobile number ending in `0000`).
3. Press **Pay Rs …**.

Expected: after **Processing [method] payment...**, the screen shows **Payment unsuccessful** with the decline message, **Status: Unsuccessful**, and buttons to **Try again** or **Choose another payment method**. No order is placed. Turn **Simulate unsuccessful payment** off before any later order.

## If you are asked

**Which story is this screen?** Read the heading, then find that title in Chapter 2, Section 2.4. The same identifier is in Table 2-395 next to the tests for its user story.

**Did the tests pass?** No test execution is claimed from this demo. The screen shows the result a person can see. Say so when the question is about a token, a lock, a callback, or an audit row.

**Is anything missing from the sidebar?** The sidebar is the short path. Recipes, wastage, invoice lines, voice commands, and the owner audit log are in **Screen list**. Staff who open them see **You do not have access to this page.**

## Flow 7. Every remaining interface

Do this signed in as the owner, the customer, or the admin, as named. Open each title from the screen list for that app. The heading must match the title. The save button reads **Save** plus that title, for example **Save Recipe list**. Press it only where a step says to. **Saved.** does not move the Flow 1 order or a commission rule. The book screens below do change stock, the recipe, an expense, a payment, or an offer. Several finance titles share one summary: revenue, commission, expenses, and the invoice table. A title that is only fields is still the specified screen.

### E1. Accounts, staff, and owner-only data

Customer registration, reset, profile, and addresses are in Flow 3. Rider registration and profile are in Flow 4. Owner sign-in, the dashboard, the staff list, and the staff lockout are in Flows 1, 2, and 6.

On the vendor portal, as the owner, open these in order.

| Title | What you check |
| --- | --- |
| Account locked | The page says the account is locked after repeated wrong passwords and tells the owner. This demo does not count five failures by itself. The page is the result the sixth attempt shows. |
| Reset password | A code and a new password, with the same 8-to-128 strength rule as the customer. |
| No access | The permission message. Staff reach this page for real in Flow 6. As the owner, opening it only shows the message. |
| Staff home | The kitchen-staff home: the board and assigned work, without finance or recipes. |
| Add or edit staff | Name, employee ID, and a duty set such as taking orders, preparing orders, or editing stock. |
| Deactivate staff | A confirmation that the person can no longer sign in. Say that past audit rows stay. The screen does not prove the stored history. |
| Bank details and payout account | The owner can see and edit the payout account. A staff member who opens this title gets **You do not have access to this page.** |

### E2. Menu, hours, and customization options

Menu list and the business profile are in Flow 2. Open the rest as the owner.

| Title | What you check |
| --- | --- |
| Operating hours and open/closed | Hours for the week and a manual close. A closed kitchen is the Margalla Grill card the customer cannot order from. |
| Add or edit item | Name, price, category, photo, description, and add-ons. A negative or non-numeric price is the error this page is for. |
| Remove item | A confirmation. If customers already have the item in a cart, checkout of that line is blocked. |
| Customization options | Sizes, flavours, add-ons, custom text, and which of those the customer is allowed to request. |

### E4. Vendor review of a custom order

1. Open **Custom order review**.
2. Read the customer's note. For the Flow 1 cake that note is **No nuts**, and the item is fragile.

Expected: the vendor can accept the request or decline it with a reason. A declined custom order tells the customer and does not go to the kitchen as an approved custom. Fragile still cannot be pooled. That exclusion was shown in Flow 1.

### E5 and E6. Capacity, pause, and buffers

Live utilisation is in Flow 2. The customer slot list and the full 7:30 PM row are in Flows 1 and 6.

| Title | What you check |
| --- | --- |
| Kitchen capacity setup | Hourly capacity and the weight of a long custom item. An invalid number is rejected and the previous value stays. |
| Temporary capacity change | A temporary lower limit, with a return to the normal limit afterwards. Confirmed orders stay. |
| Intake paused | The kitchen has stopped taking new orders. The customer is offered another time instead of a slot the kitchen cannot cook. |
| Buffers and overrides | Extra minutes for weather, Ramadan, or a known peak. The customer-facing delay text is **Delay explanation** in Flow 3. |

Preparation time and the arrival window are the **Ready by** line on the customer's live tracking screen in Flow 1. Say that the estimate includes the kitchen queue, the item, the distance, and any buffer. It is not a guaranteed clock time.

### E7. Kitchen ticket, reject, history, and voice

The live board, Accept, and Mark ready are in Flow 1.

| Title | What you check |
| --- | --- |
| New order alert | The alert for a new ticket. On the live board this is the orange highlight on the new card. |
| Order ticket | Order number, items, the custom note, and the allergen warning as the warning on the card. |
| Reject order | A reason is required. The customer is told and the order does not stay in Preparing. Do this only on a spare order, not on the delivered Flow 1 cake. |
| Order history | Past tickets, including the delivered cake, newest first. |
| Voice commands | A hands-free way to accept or mark ready. Say that the spoken command is simulated in this demo. The board buttons are the path you already used. |

### E8. Recipes, nutrition, and allergens

Open these as the owner, in this order. Then say the matching customer evidence from Flow 1: the cake shows **Allergens: Milk, egg, gluten**. The recipe quantities are not on that customer screen.

| Title | What you check |
| --- | --- |
| Recipe list | The cake recipe: flour, cream, and eggs, with the quantity per cake. Staff who open this title see **You do not have access to this page.** |
| Recipe editor | The same three quantities. Change one, press **Save Recipe editor**, and the recipe list and the planner’s “enough for N cakes” use the new quantity. A blank quantity is rejected. |
| Nutrition and allergen review | **Allergens: Milk, egg, gluten** and **420 kcal** when the cake recipe exists. If the recipe is missing, the page says there is no nutrition badge. |
| Recipe change impact | Each ingredient, the quantity per cake, and how many cakes that quantity can still make. |

### E9. Stock, wastage, and the material plan

The material requirements planner in Flow 2 is the summary. Open the rest as the owner.

| Title | What you check |
| --- | --- |
| Stock list | The ingredient table: flour, cream, and eggs, with on-hand quantities. After the delivered cake, cream is still under 3 L. |
| Add or edit ingredient | Name, unit, quantity, and reorder level. **Save Add or edit ingredient** adds that row to the stock table. A missing name or quantity is rejected. |
| Stock intake | Choose an ingredient and a purchase quantity. **Save Stock intake** increases on-hand. A stock delivery is not a customer order. |
| Dish BOM | Choose an ingredient and a quantity per cake. **Save Dish BOM** updates that line of the cake recipe. An ingredient that is not in stock is rejected. |
| Bulk BOM entry | The same save for one ingredient line. An ingredient that is not in stock is rejected. |
| Low-stock alerts | The same ingredient table. Cream is the row at or below the reorder of 3 L. |
| Notification panel | Fields for the same low-stock notice in the vendor's notification list. |
| Log wastage | Ingredient, quantity, and a reason. **Save Log wastage** reduces on-hand and keeps the loss. A quantity above what is on hand is rejected and the stock stays as it was. |
| Variance report | For each ingredient: what the delivered cakes should have used, intake, wastage, and what is left. |

### E10. Invoices, payments, refunds, and cash

The customer **Orders** tab and the owner revenue tile are in Flow 1. Open the books as the owner.

| Title | What you check |
| --- | --- |
| Invoice list | After the delivered cake this page shows **Revenue Rs 2,030**, **Commission Rs 278**, **Expenses Rs 1,200**, and one invoice: **INV-** plus the order number, **Pending – COD**, **Rs 2,030**. Expenses of Rs 1,200 are the starting demo total, not a cost of this cake. |
| Invoice detail | The same summary, plus the cake line, **Food**, **Delivery**, and the total. Cash stays **Pending – COD** until it is reconciled. |
| Payments | Choose the invoice, an amount, a method, and a reference. **Save Payments** records that payment. The same reference again does not change the total. Cash stays **Pending – COD** until it is reconciled. |
| Refunds | Choose the invoice and an amount. **Save Refunds** records the refund. It does not mark the order paid. |
| COD reconciliation | Enter the cash collected. The matching amount changes the invoice to **Reconciled – COD**. A different amount leaves it unpaid and shows the difference. |
| Flag discrepancy | A note to the administrator. The invoice is not marked paid. |

The rider screen **Collect cash** is in Flow 4. It is the same cash, seen by the rider.

### E11. Offers beyond the list

The offers list in Flow 2 shows **Weekday cake**, **Active**, **10% off before 5 pm**. Open the rest as the owner.

| Title | What you check |
| --- | --- |
| Create or edit offer | Name and what it does. **Save Create or edit offer** adds it to the offers list. An offer outside its window does not change the customer total. The customer sees that refusal on **Voucher and offers sheet**. |
| Combo builder | Name, items separated by commas, and a bundle price. **Walnut brownie** is sold out, so a combo that includes it is rejected and is not offered. |
| Offer performance | Each offer and how many times it was used. The weekday cake offer starts at **used 0 times**. Zero is not an error. |

### E12. Finance beyond the dashboard

The finance dashboard shows **Revenue**, **Commission**, **Expenses**, and **Left**. It does not list invoice rows. Open the rest as the owner. A staff member who opens any of these sees **You do not have access to this page.**

| Title | What you check |
| --- | --- |
| Commission and payouts | The same tiles as **Invoice list**. Commission on the cake food amount is **Rs 278**. The field under the tiles is deductions per order. |
| Expenses | The expenses tile is **Rs 1,200**. The fields are category and date. |
| Add expense | The starting line is **Starting costs: Rs 1,200**. Enter a category, an amount, and a date. **Save Add expense** adds the line and the expenses total increases by that amount. A negative amount is rejected and the total stays as it was. |
| Net profit and dish margins | The same tiles. The cake line says the margin is unavailable, because the recipe has quantities and no ingredient cost. |
| Export report | Press **Download report**. The file has the same revenue, commission, expenses, and left figures. The download does not change them. |

### E14 and E15. Fleet choice and the vendor tariff

| Title | What you check |
| --- | --- |
| Delivery settings | The vendor's own riders, a partner fleet, or both. The customer's fragile cake still cannot use pooled delivery. |
| Tariff settings | The vendor view of base fee, per-kilometre rate, waiting, and weather or peak. The waiting rate in rupees is not filled in, because it is not decided. The rider's **Tariff settings** screen is the rider's copy of the same parts. |

### E18 and E19. Vendor feedback and the vendor assistant

| Title | What you check |
| --- | --- |
| Product feedback | Ratings and comments for a dish, separate from the rider's rating. |
| Report a problem | The vendor files a problem against an order. This is not the customer's complaint form and not the rider's report. |
| Vendor assistant | The same scripted assistant, limited to vendor tasks. Ask it for a recipe quantity while thinking of a staff account: staff are not given recipe data. The reply in this demo is scripted. |

### E20. Vendor application before the kitchen exists

These four pages are the application a new vendor fills before an administrator approves them. Open them as the owner only to show the form. Do not treat **Save** as a new approved kitchen.

| Title | What you check |
| --- | --- |
| Vendor application 1: business details | Business name, type, contact, and area. |
| Vendor application 2: documents | The documents the administrator will review. |
| Vendor application 3: bank details | The payout account submitted with the application. |
| Application status | Pending, approved, or needs more information. An unapproved vendor is not offered to customers. |

The administrator's review of this application is **Vendor application review** and **Verification queue** in Flow 5.

### E21 and E22. Owner audit and the vendor layout

| Title | What you check |
| --- | --- |
| Audit log (owner only) | Actions on this kitchen, with the person and the time. Staff who open it see **You do not have access to this page.** The page does not prove a row cannot be edited. The administrator's copy is **Audit investigation** and **Export audit log** in Flow 5. |
| Responsive portal layouts | Narrow the browser until the sidebar is behind the menu button. The same pages remain reachable. Widen the window again. |

### What every screen in this script is for

Flows 1 to 7 name all 189 interfaces: 48 customer, 43 rider, 69 vendor, 25 administrator, and 4 shared. Shared failure screens are in Flow 3 and apply inside every app. A title in a table is a step: open it, check the sentence, then go back. A step that does not name a button does not ask you to change demo data.

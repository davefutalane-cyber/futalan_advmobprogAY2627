# Yanmar Dave E. Futalan, IT
## INF233
## CTADMOBL Advance Mobile Programming


A Flutter Project that focuses on advance topics. Covering the web to mobile transactions

## Lab Activity Instance 1



## DISCUSSION


- Lab 1 - Theme (Dark/Light Mode):

  Sa activity na ito, natutunan ko kung paano gumawa ng theme switching sa Flutter, kung saan pwedeng magpalit ang app between light mode and dark mode gamit ang switch. Natutunan ko rin na kapag theme ang binabago, buong application ang naaapektuhan, kaya mas okay gumamit ng app state management.

  Ephemeral State:

  Natutunan ko na ang ephemeral state ay state na ginagamit lang sa isang screen or widget. Example nito yung counter, kasi yung value niya ay nagbabago lang sa CounterScreen. Ginamit ko ang `setState()` para ma-update yung counter kapag pinindot ang plus button.

  App State:

  Natutunan ko na ang app state naman ay state na pwedeng makaapekto sa buong app or sa maraming screens. tulad nung dark/light mode theme. Ginamit ko ang `Provider` para ma-share at ma-manage yung theme state sa buong application.

  setState vs Provider:

  Natutunan ko na ang `setState()` ay mas bagay gamitin kapag simple and local changes lang, tulad ng counter. Ang `Provider` naman ay mas bagay gamitin kapag shared state, tulad ng theme mode, kasi kailangan siyang ma-access ng different parts ng app.

- Lab Activity 2 - API:

  Sa activity na ito, gumawa ako ng Flutter app na kumukuha ng product data mula sa API endpoint gamit ang service class. Ang `ProductService` ang responsable sa pag-request ng data, ang `Product` model naman ang nagco-convert ng JSON response into Dart objects, at ang screens ang nagpapakita ng data sa user interface.

  Ginamit ang design pattern na may separate folders para sa `models`, `services`, `screens`, `providers`, at `widgets`. Mas organized ito dahil hiwalay ang data structure, API request, UI screens, app state, at reusable widgets. Kapag may kailangang baguhin, mas madaling hanapin kung saang file ito dapat i-update.

  Nagdagdag din ako ng enhancements: search bar sa taas ng product list, details page kapag pinindot ang product card, at settings page kung saan nilipat ang dark/light mode switch. Ang theme switching ay gumagamit pa rin ng `Provider` dahil app state ito na nakakaapekto sa buong application.


- Lab Activity 3 - Cart API:
Sa activity na ito, gumawa ako ng Flutter app feature na kumukuha ng cart data mula sa API endpoint gamit ang service class. Ang CartService ang responsable sa pag-request ng cart data, ang Cart at CartProduct model naman ang nagco-convert ng JSON response into Dart objects, at ang screens ang nagpapakita ng cart data sa user interface.

Ginamit pa rin ang design pattern na may separate folders para sa models, services, screens, providers, at widgets. Mas organized to dahil hiwalay ang data structure, API request, UI screens, app state, at reusable widgets. Kapag may kailangang baguhin, mas madaling hanapin kung saang file ito dapat i-update.

Nagdagdagdin ako ng enhancements: cart screen na nagpapakita ng cart products mula sa API, detail screen kapag pinindot ang cart item, Chat button na ginawang FloatingActionButton, at Confirm Order button gamit ang POST /carts/add endpoint. Natutunan ko rin kung paano gumamit ng GET request para kumuha ng data at POST request para mag-send ng cart transaction sa API.


- Lab Activity 4 - Persistent Authentication:

Gumawa ako ng authentication flow gamit ang DummyJSON API, `SharedPreferences`, `UserService`, `User` model, `SplashScreen`, at `SignInScreen`. Ang `UserService` ang responsable sa pag-login ng user sa API endpoint, pag-save ng user data sa local storage, pagkuha ulit ng saved data, pag-check kung logged in ang user, at pag-logout.

Ang `User` model ang nagco-convert ng API response into Dart object para mas madali gamitin ang fields tulad ng id, username, email, firstName, lastName, gender, image, accessToken, at refreshToken. Pagkatapos mag-login, sine-save ang user data sa `SharedPreferences` para kahit i-restart ang app, matatandaan pa rin ng application kung naka-login ang user.

Sa flow ng app, ang `SplashScreen` ang unang screen na binubuksan. Dito chine-check kung may saved token sa `SharedPreferences`. Kapag may token, diretso ang user sa `HomeScreen`; kapag wala, pupunta siya sa `SignInScreen`. Ang `SignInScreen` naman ang kumukuha ng username at password, gumagamit ng `UserService.loginUser()`, at sine-save ang authenticated user data.

Mas malinaw ang updated design pattern dahil hiwalay ang bawat responsibility. Ang `models/user.dart` ay para sa user data format, ang `services/user_service.dart` ay para sa authentication at local storage logic, at ang screens tulad ng splash, sign-in, profile, at cart ay para sa UI at navigation. Dahil dito, hindi nahahalo ang API logic sa UI code.

Para sa enhancements, gumawa ako ng custom UI para sa splash screen at sign-in screen. Gumawa rin ako ng `ProfileScreen` na nagre-render ng saved user data gamit ang `User` model. Sa cart screen, ginamit ang saved user id mula sa authenticated user para ang cart data ay manggaling sa `/carts/user/{userId}` endpoint. Dahil dito, ang cart na lumalabas ay naka-base sa kasalukuyang naka-login na user.


- Lab Activity 5 - Firebase Authentication:

Sa activity na ito, dinagdagan ko ang authentication system ng DummyJSON at Firebase login. Sa DummyJSON, sine-send ng `UserService` ang username at password sa `/auth/login`, tapos sine-save ang user data at token sa `SharedPreferences`. Sa Firebase naman, ginagamit ang email at password para sa signup at sign-in.

Gumawa rin ako ng signup form na may first name, last name, age, contact number, username, email, at password validation. Ang `UserService` ang naghahandle ng sign-in, account creation, sign-out, username update, password change, at account deletion. Sa `ProfileScreen`, ipinapakita ang details depende kung DummyJSON o Firebase ang login type.

Mas secure at practical ang Firebase dahil hindi kailangang mag-store ng password sa application. May persistent session, automatic token management, at puwedeng i-manage ang users sa Firebase Console. Dahil hiwalay ang authentication logic sa UI, mas organized at madaling i-maintain ang code.

- Lab Activity 6 - Firebase Cloud Firestore Chat:

Sa activity na ito, gumawa ako ng real-time chat gamit ang Firebase Cloud Firestore. Ang `Users` collection ay naglalaman ng profile ng bawat registered user, habang ang `chat_rooms` collection at `messages` subcollection ay naglalaman ng conversations at messages.

Gumamit ako ng sorted user IDs para pareho ang chat room ng dalawang users. Hindi kasama ang kasalukuyang logged-in user sa chat list at naka-block din ang self-chat para maiwasan ang `uid_uid` chat room at maling sender/receiver status.
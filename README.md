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
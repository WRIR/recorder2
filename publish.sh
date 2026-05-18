#!/bin/bash
#
for sPFile in *.pid
do
	sPID=$(< "${sPFile}")
	if ps -q "${sPID}" > /dev/null
	then
		echo "still capturing $sPID"
	else
		echo "move ${sPFile%pid}mp3"
	fi
done
#
#{"title": "Panoramic / Club Unity",
#"show": "",
#"presenter": "",
#"presenter2": "",
#"datestamp": "202605161900",
#"dateunix": "Sat May 16 19:00:00 EDT 2026",
#"mp3": "https://vault.wrir.org/shows/202605161900.PanoramicClubUnity.mp3",
#"oga": "https://vault.wrir.org/shows/202605161900.PanoramicClubUnity.ogg",
#"type": "music",
#"poster": "https://www.wrir.org/wp-content/uploads/2021/10/artworks-YSWRloCNAQYiywgK-NEPp9g-t500x500-100x100.jpg",
#"poster2": "https://www.wrir.org/wp-content/uploads/2021/10/artworks-YSWRloCNAQYiywgK-NEPp9g-t500x500-100x100.jpg",
#"showurl": "https://www.wrir.org/show/panoramic-clubunity/"}

#root@archiver-v2:~/recorder2# cat *Panor*.txt
#Saturday|1900|PanoramicClubUnity|"Panoramic / Club Unity"|music|tommy-2600|https://www.wrir.org/show/panoramic-clubunity/|https://www.wrir.org/wp-content/uploads/2021/10/artworks-YSWRloCNAQYiywgK-NEPp9g-t500x500-100x100.jpg|
#root@archiver-v2:~/recorder2# cat *Panor*.json
#{"items":[{"id":22438880,"persona_id":165958,"show_id":246160,"start":"2026-05-16T23:00:00+0000","end":"2026-05-17T01:00:00+0000","duration":7200,"timezone":"America/New_York","category":"Music","title":"Club Unity no. 151 w/ TOMMY 2600","description":"<p>Tommy 2600 spinning LIVE for the first time in the new studio tonight !!!</p><p>2 hour mostly vinyl mix of HOUSE, CLUB AND MORE ON CLUB UNITY!!!</p>","since":2022,"url":"https://www.instagram.com/club_unity_online/","hide_dj":0,"image":"https://farm4.staticflickr.com/3880/14571234989_c3487339c4_m.jpg","automation":0,"episode_name":"Club Unity no. 151 w/ TOMMY 2600","episode_description":"<p>Tommy 2600 spinning LIVE for the first time in the new studio tonight !!!</p><p>2 hour mostly vinyl mix of HOUSE, CLUB AND MORE ON CLUB UNITY!!!</p>","spinsCount":"0","_links":{"self":{"href":"https://spinitron.com/api/shows/22438880"},"persona":{"href":"https://spinitron.com/api/personas/165958"},"show":{"href":"https://spinitron.com/api/shows/246160"},"spins":{"href":"https://spinitron.com/api/spins?playlist_id=22438880"}}}],"_links":{"self":{"href":"https://spinitron.com/api/playlists?count=1&page=1&per-page=1"},"first":{"href":"https://spinitron.com/api/playlists?count=1&page=1&per-page=1"},"last":{"href":"https://spinitron.com/api/playlists?count=1&page=25484&per-page=1"},"next":{"href":"https://spinitron.com/api/playlists?count=1&page=2&per-page=1"}},"_meta":{"totalCount":25484,"pageCount":25484,"currentPage":1,"perPage":1}}root@archiver-v2:~/recorder2# 


let instances = [
    "anarchist.nexus",
    "ani.social",
    "api-dev.rabotaem.app",
    "aussie.zone",
    "awful.systems",
    "beehaw.org",
    "community.asin-hhc.org",
    "cozyver.se",
    "discuss.online",
    "discuss.tchncs.de",
    "enterprise.lemmy.ml",
    "europe.pub",
    "feddit.cl",
    "feddit.dk",
    "feddit.it",
    "feddit.nl",
    "feddit.nu",
    "feddit.online",
    "feddit.org",
    "feddit.uk",
    "fedinsfw.app",
    "forum.guncadindex.com",
    "hexbear.net",
    "infosec.pub",
    "jlai.lu",
    "lemdro.id",
    "leminal.space",
    "lemmus.org",
    "lemmy.1095.me",
    "lemmy.blahaj.zone",
    "lemmy.ca",
    "lemmy.cafe",
    "lemmy.dbzer0.com",
    "lemmy.ml",
    "lemmy.nz",
    "lemmy.org",
    "lemmy.sdf.org",
    "lemmy.today",
    "lemmy.world",
    "lemmy.wtf",
    "lemmy.zip",
    "lemmygrad.ml",
    "nord.pub",
    "pawb.social",
    "piefed.blahaj.zone",
    "piefed.ca",
    "piefed.social",
    "piefed.world",
    "piefed.zip",
    "programming.dev",
    "quokk.au",
    "reddthat.com",
    "retrolemmy.com",
    "sh.itjust.works",
    "sopuli.xyz",
    "startrek.website",
    "szmer.info",
    "test2.lemmy.ddenis.info",
    "ttrpg.network"
];

document.addEventListener('readystatechange', handleNavigation);

let previousReadyState;

function handleNavigation() {
    if (previousReadyState === document.readyState) return;
    previousReadyState = document.readyState;
    
    // Wait until the page is fully loaded
    if (document.readyState !== 'complete') return;
    
    // Double check that host matches one of the instances
    if (matchesHost(document.location.host, instances)) {
        openInThunder();
    }
}

function matchesHost(host, allowedHosts) {
    return allowedHosts.includes(host);
}

function openInThunder() {
    let url = new URL('thunder:' + document.location.href.slice(document.location.protocol.length));
    window.location.href = url;
}

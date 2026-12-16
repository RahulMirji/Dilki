import Image from "next/image";
import firstAvatar from "../assets/avatars/v1-female-01.webp";
import secondAvatar from "../assets/avatars/v1-female-02.webp";
import { Icon } from "./icon";

export function PhonePreview() {
  return <figure className="phone-scene" aria-label="Illustration of the Dilki app showing example host profiles">
    <div className="phone-backdrop" />
    <div className="phone-shell">
      <div className="phone-screen">
        <div className="phone-status"><span>9:41</span><span className="phone-island" /><span className="phone-reception">▮▮▮ <span className="phone-battery" /></span></div>
        <div className="preview-toolbar"><Icon name="menu" width={16} height={16} /><span>Dilki<span className="preview-dot">.</span></span><span className="preview-user">A</span></div>
        <div className="preview-copy"><p>Find your next<br />conversation<span>.</span></p></div>
        <div className="preview-filters"><span>All</span><span>English</span><span>Hindi</span></div>
        <div className="preview-hosts">{[{ name: "Ananya", language: "English · Hindi", image: firstAvatar }, { name: "Priya", language: "Hindi · English", image: secondAvatar }].map(host => <div className="preview-host" key={host.name}>
          <Image src={host.image} alt="" width={82} height={105} sizes="82px" priority />
          <div><strong>{host.name}<span className="verified-mark"><Icon name="check" width={9} height={9} /></span></strong><small>{host.language}</small><span className="preview-call"><Icon name="phone" width={11} height={11} />Voice</span><span className="preview-call"><Icon name="video" width={11} height={11} />Video</span></div>
        </div>)}</div>
        <div className="preview-bottom-nav"><Icon name="home" width={18} height={18} /><Icon name="search" width={18} height={18} /><Icon name="chat" width={18} height={18} /></div>
        <div className="phone-home-indicator" />
      </div>
    </div>
    <div className="conversation-note"><Icon name="waveform" width={27} height={27} /><span>Your kind of<br /><strong>conversation.</strong></span></div>
    <span className="floating-chat"><Icon name="chat" width={30} height={30} /></span>
    <figcaption>App preview · Illustrative profiles</figcaption>
  </figure>;
}

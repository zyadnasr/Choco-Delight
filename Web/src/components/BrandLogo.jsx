export default function BrandLogo({ dark, large = false }) {
  return <span className={`brand-logo${large ? ' brand-logo-large' : ''}`}><span className={`brand-logo-mark ${dark ? 'mark-dark' : 'mark-light'}`} /><span>Choco <b>Delight</b></span></span>;
}

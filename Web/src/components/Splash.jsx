import BrandLogo from './BrandLogo';

function Splash() {
  return <main className="splash-screen" aria-label="Choco Delight loading">
    <div className="splash-lockup">
      <BrandLogo dark large />
      <div className="splash-divider" aria-hidden="true" />
      <span className="splash-tagline">Wholesale chocolate marketplace for retailers</span>
    </div>
  </main>;
}

export default Splash;

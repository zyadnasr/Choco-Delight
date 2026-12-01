import PageTitle from '../PageTitle';

function SignInPhone({ onBack, onEmail }) { return <main className="page auth-page"><PageTitle title="Sign in with phone" onBack={onBack} /><p className="muted">We will send a verification code to your phone.</p><label>Phone number<input type="tel" placeholder="+20 100 000 0000" /></label><button className="button primary">Send verification code</button><button className="text-button" onClick={onEmail}>Use email instead</button></main>; }
export default SignInPhone;

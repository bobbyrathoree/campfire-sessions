import { FireProvider, useFireContext } from './hooks/useFireViewModel';
import DeviceFrame from './components/ui/DeviceFrame';
import HomeView from './views/HomeView';
import FireView from './views/FireView';

function AppContent() {
  const { isInFire } = useFireContext();
  return isInFire ? <FireView /> : <HomeView />;
}

function App() {
  return (
    <FireProvider>
      <DeviceFrame>
        <AppContent />
      </DeviceFrame>
    </FireProvider>
  );
}

export default App;

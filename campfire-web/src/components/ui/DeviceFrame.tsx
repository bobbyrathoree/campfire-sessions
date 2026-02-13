import type { ReactNode } from 'react';

interface DeviceFrameProps {
  children: ReactNode;
}

export default function DeviceFrame({ children }: DeviceFrameProps) {
  return (
    <div className="min-h-screen flex items-center justify-center bg-stone/30 p-4">
      {/* On narrow screens, render full width */}
      <div className="block sm:hidden w-full min-h-screen">
        {children}
      </div>

      {/* On wider screens, show device frame */}
      <div className="hidden sm:block">
        <div className="relative" style={{ width: 390, height: 844 }}>
          {/* Phone frame */}
          <div
            className="absolute inset-0 rounded-[40px] border-[4px] border-gray-800 bg-cream overflow-hidden shadow-2xl"
          >
            {/* Notch / Dynamic Island */}
            <div className="absolute top-0 left-1/2 -translate-x-1/2 z-30">
              <div className="w-[126px] h-[34px] bg-black rounded-b-[18px]" />
            </div>

            {/* Content area */}
            <div className="absolute inset-0 pt-[34px] pb-[20px] flex flex-col overflow-hidden">
              {children}
            </div>

            {/* Home indicator */}
            <div className="absolute bottom-2 left-1/2 -translate-x-1/2 w-[134px] h-[5px] bg-gray-800/30 rounded-full z-30" />
          </div>
        </div>
      </div>
    </div>
  );
}

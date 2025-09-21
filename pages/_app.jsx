import '@/assets/base.css';
import { Layout } from '@/components/Layout';
import { ThemeProvider } from 'next-themes';
import { Toaster } from 'react-hot-toast';
import { Inter } from 'next/font/google';

// Load Inter font with Next.js optimization
const inter = Inter({
  subsets: ['latin'],
  weight: ['400', '700', '800'],
  display: 'swap',
});

export default function MyApp({ Component, pageProps }) {
  return (
    <ThemeProvider>
      <main className={inter.className}>
        <Layout>
          <Component {...pageProps} />
          <Toaster />
        </Layout>
      </main>
    </ThemeProvider>
  );
}

import { ButtonLink } from '@/components/Button';
import { Container, Spacer, Wrapper } from '@/components/Layout';
import Link from 'next/link';
import styles from './Hero.module.css';

const Hero = () => {
  return (
    <Wrapper>
      <div>
        <h1 className={styles.title}>
          <span className={styles.nextjs}>Depo-IQ</span>
          <span className={styles.mongodb}>Community</span>
        </h1>
        <Container justifyContent="center" className={styles.buttons}>
          <Container>
            <Link legacyBehavior passHref href="/feed">
              <ButtonLink className={styles.button}>Explore Feed</ButtonLink>
            </Link>
          </Container>
          <Spacer axis="horizontal" size={1} />
          <Container>
            <ButtonLink
              href="https://github.com/mianmuneebajaz2/nextjs-app"
              type="secondary"
              className={styles.button}
            >
              GitHub
            </ButtonLink>
          </Container>
        </Container>
        <p className={styles.subtitle}>
          A community for Depo-IQ users to share their knowledge and
          experiences.
        </p>
      </div>
    </Wrapper>
  );
};

export default Hero;

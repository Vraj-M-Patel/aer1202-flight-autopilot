import { useEffect, useState } from 'react'
import { AltitudePanel } from './components/AltitudePanel'
import { FaultDetection } from './components/FaultDetection'
import { GroundTrack } from './components/GroundTrack'
import { Hero } from './components/Hero'
import { HowItWorks } from './components/HowItWorks'
import { MissionScrubber } from './components/MissionScrubber'
import { ResultsGallery } from './components/ResultsGallery'
import { RudderHunting } from './components/RudderHunting'
import { SiteFooter } from './components/SiteFooter'
import type { DetectionData } from './data/detectionTypes'
import { isDetectionData } from './data/detectionTypes'
import type { HuntingData } from './data/huntingTypes'
import { isHuntingData } from './data/huntingTypes'
import type { MissionData } from './data/missionTypes'
import { useMissionPlayback } from './hooks/useMissionPlayback'

const MISSION_URL = '/data/mission.json'
const HUNTING_URL = '/data/hunting.json'
const DETECTION_URL = '/data/detection.json'

function isMissionData(value: unknown): value is MissionData {
  if (!value || typeof value !== 'object') return false
  const v = value as MissionData
  return Array.isArray(v.waypoints) && Array.isArray(v.samples) && v.samples.length > 0
}

export default function App() {
  const [data, setData] = useState<MissionData | null>(null)
  const [error, setError] = useState<string | null>(null)
  // undefined = still loading; null = failed / unavailable; HuntingData = loaded
  const [huntingData, setHuntingData] = useState<HuntingData | null | undefined>(undefined)
  // undefined = still loading; null = failed / unavailable; DetectionData = loaded
  const [detectionData, setDetectionData] = useState<DetectionData | null | undefined>(undefined)
  const playback = useMissionPlayback(data, { wallDurationSec: 10 })

  useEffect(() => {
    let cancelled = false
    ;(async () => {
      try {
        const res = await fetch(MISSION_URL, { cache: 'no-cache' })
        if (!res.ok) throw new Error(`Could not load ${MISSION_URL} (HTTP ${res.status})`)
        const json: unknown = await res.json()
        if (!isMissionData(json)) throw new Error('mission.json is missing waypoints/samples')
        if (!cancelled) {
          setData(json)
          setError(null)
        }
      } catch (e) {
        if (!cancelled) {
          setData(null)
          setError(e instanceof Error ? e.message : 'Failed to load mission data')
        }
      }
    })()
    return () => {
      cancelled = true
    }
  }, [])

  useEffect(() => {
    let cancelled = false
    ;(async () => {
      try {
        const res = await fetch(HUNTING_URL, { cache: 'no-cache' })
        if (!res.ok) throw new Error(`HTTP ${res.status}`)
        const json: unknown = await res.json()
        if (!isHuntingData(json)) throw new Error('Invalid hunting data')
        if (!cancelled) setHuntingData(json)
      } catch {
        if (!cancelled) setHuntingData(null) // mark explicitly unavailable
      }
    })()
    return () => {
      cancelled = true
    }
  }, [])

  useEffect(() => {
    let cancelled = false
    ;(async () => {
      try {
        const res = await fetch(DETECTION_URL, { cache: 'no-cache' })
        if (!res.ok) throw new Error(`HTTP ${res.status}`)
        const json: unknown = await res.json()
        if (!isDetectionData(json)) throw new Error('Invalid detection data')
        if (!cancelled) setDetectionData(json)
      } catch {
        if (!cancelled) setDetectionData(null) // mark explicitly unavailable
      }
    })()
    return () => {
      cancelled = true
    }
  }, [])

  const tEnd = data?.samples[data.samples.length - 1]?.t

  const playMission = () => {
    document.getElementById('mission')?.scrollIntoView({ behavior: 'smooth', block: 'start' })
    playback.play()
  }

  return (
    <main>
      <Hero onPlayMission={playMission} playDisabled={!data} />

      <section id="mission" className="mission-section" aria-labelledby="mission-h">
        <div className="section-head">
          <h2 id="mission-h">Mission telemetry</h2>
          {data?.meta?.source ? <p className="status mono">{data.meta.source}</p> : null}
        </div>

        <div className="mission-meta">
          <div>
            <span>Samples</span>
            <strong className="mono">{data ? data.samples.length.toLocaleString() : '—'}</strong>
          </div>
          <div>
            <span>Duration</span>
            <strong className="mono">{tEnd != null ? `${tEnd.toFixed(0)} s` : '—'}</strong>
          </div>
          <div>
            <span>Plant</span>
            <strong className="mono">drone_6dof_Q2</strong>
          </div>
          <div>
            <span>Exported</span>
            <strong className="mono">{data?.meta?.exported?.slice(0, 10) ?? '—'}</strong>
          </div>
        </div>

        {error ? <p className="status">Error: {error}</p> : null}
        {!error && (!data || !playback.sample) ? (
          <p className="status loading-pulse">Loading telemetry…</p>
        ) : null}

        {data && playback.sample ? (
          <>
            <MissionScrubber
              data={data}
              sample={playback.sample}
              t={playback.t}
              duration={playback.duration}
              playing={playback.playing}
              onSeek={playback.seek}
              onToggle={playback.toggle}
            />
            <div className="mission-panels">
              <GroundTrack data={data} sample={playback.sample} />
              <AltitudePanel data={data} sample={playback.sample} />
            </div>
          </>
        ) : null}
      </section>

      <HowItWorks />

      {huntingData === undefined ? null : huntingData ? (
        <RudderHunting data={huntingData} />
      ) : (
        <section id="hunting" className="hunting-section">
          <p className="status">Hunting data unavailable</p>
        </section>
      )}

      {detectionData === undefined ? null : detectionData ? (
        <FaultDetection data={detectionData} />
      ) : (
        <section id="detection" className="detection-section">
          <p className="status">Detection data unavailable</p>
        </section>
      )}

      <ResultsGallery />
      <SiteFooter />
    </main>
  )
}

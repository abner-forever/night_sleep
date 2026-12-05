import { useEffect, useRef, useState } from 'react'
import { AudioLines, Pause, Play } from '../ui/Icons.jsx'
import Reveal from '../ui/Reveal.jsx'
import ocean from '../../../../assets/noise/ocean.m4a?url'
import fire from '../../../../assets/noise/fire.m4a?url'
import forest from '../../../../assets/noise/forest.m4a?url'
import stream from '../../../../assets/noise/stream.m4a?url'
import wind from '../../../../assets/noise/wind.m4a?url'
import oceanCover from '../../../../assets/images/ocean.jpg'
import fireCover from '../../../../assets/images/fire.jpg'
import forestCover from '../../../../assets/images/forest.jpg'
import streamCover from '../../../../assets/images/waterfall.jpg'
import windCover from '../../../../assets/images/night-lake.jpg'

const tracks = [
  { name: '海浪', audio: ocean, cover: oceanCover },
  { name: '篝火', audio: fire, cover: fireCover },
  { name: '森林', audio: forest, cover: forestCover },
  { name: '溪流', audio: stream, cover: streamCover },
  { name: '风声', audio: wind, cover: windCover },
]

export default function NoiseSample({ children, delay }) {
  const audioRef = useRef(null)
  const remaining = useRef(tracks)
  const [track, setTrack] = useState(null)
  const [status, setStatus] = useState('idle')

  useEffect(() => {
    const audio = audioRef.current
    const stop = () => audio.pause()
    window.addEventListener('pagehide', stop)
    return () => {
      window.removeEventListener('pagehide', stop)
      stop()
    }
  }, [])

  async function play() {
    const audio = audioRef.current
    const source = audio.src
    setStatus('loading')
    try {
      await audio.play()
    } catch (error) {
      if (audio.src === source && error.name !== 'AbortError') setStatus('error')
    }
  }

  function shuffle() {
    // 每轮听遍五种声音，换轮时也避开刚选过的那一段。
    const pool = remaining.current.length ? remaining.current : tracks
    const previous = audioRef.current.getAttribute('src')
    const choices = pool.filter((item) => item.audio !== previous)
    const next = choices[Math.floor(Math.random() * choices.length)]
    remaining.current = pool.filter((item) => item !== next)
    setTrack(next)
    audioRef.current.src = next.audio
    play()
  }

  function togglePlayback() {
    const audio = audioRef.current
    if (!audio.paused) {
      audio.pause()
      return
    }
    if (audio.error) audio.load()
    play()
  }

  const active = status === 'playing' || status === 'loading'
  const action = status === 'error' ? '重试' : active ? '暂停' : '播放'

  return (
    <Reveal className="feature feature--sound" delay={delay}>
      <img className="sound-cover" src={track?.cover ?? oceanCover} alt="" loading="lazy" />
      <audio ref={audioRef} preload="none"
        onPlaying={(event) => { if (!event.currentTarget.paused) setStatus('playing') }}
        onWaiting={(event) => { if (!event.currentTarget.paused) setStatus('loading') }}
        onPause={(event) => {
          if (event.currentTarget.paused) setStatus(event.currentTarget.error ? 'error' : 'idle')
        }}
        onEnded={() => setStatus('idle')}
        onError={(event) => { if (event.currentTarget.error) setStatus('error') }}
      />
      <div className="sound-controls" data-status={status}>
        <button className="feature__icon sound-shuffle" type="button" onClick={shuffle}
          aria-label={track ? '随机换一段自然音效' : '随机试听自然音效'}>
          <AudioLines size={20} />{track ? '换一段' : '试听音效'}
        </button>
        {track && (
          <button className="sound-transport" type="button" onClick={togglePlayback}
            aria-label={action + track.name} title={action + track.name}>
            {active ? <Pause size={16} /> : <Play size={16} />}
            {status === 'loading' ? track.name + ' · 加载中' : track.name}
          </button>
        )}
        <span role="status" className={status === 'error' ? 'sound-error' : 'sr-only'}>
          {status === 'error' ? '加载失败，可重试' : status === 'playing' ? '正在播放' + track.name : ''}
        </span>
      </div>
      {children}
    </Reveal>
  )
}

import { useEffect, useRef, useState } from 'react'
import { AudioLines, Pause, Play } from '../ui/Icons.jsx'
import './NoiseSample.css'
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
  { name: '篝火', audio: fire, cover: fireCover, position: 'center 93%' },
  { name: '森林', audio: forest, cover: forestCover },
  { name: '溪流', audio: stream, cover: streamCover },
  { name: '风声', audio: wind, cover: windCover },
]

export default function NoiseSample() {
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
    const choices = pool.filter((item) => item !== track)
    const next = choices[Math.floor(Math.random() * choices.length)]
    select(next)
  }

  function select(next) {
    const audio = audioRef.current
    if (next !== track) {
      const pool = remaining.current.length ? remaining.current : tracks
      remaining.current = pool.filter((item) => item !== next)
      setTrack(next)
      audio.src = next.audio
      play()
      return
    }
    if (!audio.paused) {
      audio.pause()
      return
    }
    if (audio.error) audio.load()
    play()
  }

  const feedback = {
    idle: '',
    loading: '正在加载' + track?.name,
    playing: '正在播放' + track?.name,
    error: track?.name + '加载失败，点按可重试',
  }
  const active = status === 'playing' || status === 'loading'
  const action = status === 'error' ? '重试' : active ? '暂停' : '播放'

  return (
    <section id="sounds" aria-labelledby="sounds-title" className="samples container">
      <audio ref={audioRef} preload="none"
        onPlaying={(event) => { if (!event.currentTarget.paused) setStatus('playing') }}
        onWaiting={(event) => { if (!event.currentTarget.paused) setStatus('loading') }}
        onPause={(event) => {
          if (event.currentTarget.paused) setStatus(event.currentTarget.error ? 'error' : 'idle')
        }}
        onEnded={() => setStatus('idle')}
        onError={(event) => { if (event.currentTarget.error) setStatus('error') }}
      />
      <div className="samples__header">
        <h2 className="section-title" id="sounds-title">听一段自然音</h2>
        <button type="button" className="samples__shuffle" data-playing={status === 'playing'} onClick={shuffle}>
          <AudioLines size={20} />随机试听
        </button>
      </div>
      <div className="samples__list">
        {tracks.map((item) => {
          const current = item === track
          const playing = current && active
          const loading = current && status === 'loading'
          return (
            <button key={item.name} type="button" className="sample"
              aria-label={(current ? action : '播放') + item.name}
              data-playing={playing} onClick={() => select(item)}>
              <img src={item.cover} alt="" loading="lazy" style={{ objectPosition: item.position }} />
              {item.name}
              <span className="sample__icon">
                {loading ? <AudioLines size={18} /> : playing ? <Pause size={18} /> : <Play size={18} />}
              </span>
            </button>
          )
        })}
      </div>
      <p role="status" className={status === 'error' ? 'samples__error' : 'sr-only'}>
        {feedback[status]}
      </p>
    </section>
  )
}

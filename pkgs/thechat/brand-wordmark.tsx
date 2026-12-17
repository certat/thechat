// Copyright (c) 2015-present Mattermost, Inc. All Rights Reserved.
// See LICENSE.txt for license information.
// Brand mark: "Comments alt font awesome.svg" by Dave Gandy (Font Awesome), CC BY-SA 3.0.

import React from 'react';
import styled from 'styled-components';

type Props = {
    width?: number;
    height?: number;
    className?: string;
}

const Wordmark = styled.span`
    display: inline-flex;
    align-items: center;
    gap: 8px;
    color: var(--center-channel-color, #1e325c);
    font-family: 'Open Sans', sans-serif;
    font-size: 20px;
    font-weight: 700;
    letter-spacing: -0.01em;
    line-height: 1;
    white-space: nowrap;
`;

export default (props: Props) => {
    const size = props.height ?? 24;

    return (
        <Wordmark className={props.className}>
            <svg
                viewBox='@VIEWBOX@'
                width={size}
                height={size}
                role='img'
                aria-hidden={true}
                focusable={false}
            >
                <g transform='@TRANSFORM@'>
                    <path
                        fill='currentColor'
                        d='@PATH_D@'
                    />
                </g>
            </svg>
            <span>{'@BRAND_NAME@'}</span>
        </Wordmark>
    );
};

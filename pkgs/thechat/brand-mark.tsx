// Copyright (c) 2015-present Mattermost, Inc. All Rights Reserved.
// See LICENSE.txt for license information.
// Brand mark: "Comments alt font awesome.svg" by Dave Gandy (Font Awesome), CC BY-SA 3.0.

import React from 'react';
import {useIntl} from 'react-intl';

export default function BrandLogo(props: React.HTMLAttributes<HTMLSpanElement>) {
    const {formatMessage} = useIntl();

    return (
        <span {...props}>
            <svg
                viewBox='@VIEWBOX@'
                role='img'
                aria-label={formatMessage({
                    id: 'generic_icons.mattermost',
                    defaultMessage: '@BRAND_NAME@ Logo',
                })}
            >
                <g transform='@TRANSFORM@'>
                    <path
                        fill='currentColor'
                        d='@PATH_D@'
                    />
                </g>
            </svg>
        </span>
    );
}

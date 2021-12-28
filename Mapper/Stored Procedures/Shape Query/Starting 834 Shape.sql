SHAPE 
	{
	SELECT 	* 
	FROM 		DataOut834ISA
	}  AS KEY62 
	APPEND 
		(
			{
			SELECT 	* 
			FROM 		DataOut834GE
			}  AS KEY65 
			RELATE 
				'mapJobsID' TO 'mapJobsID',
				'RecordID' TO 'ParentRecordID'
		) AS KEY65,
		(
			( 
				SHAPE 
					{
					SELECT 	* 
					FROM 		DataOut834GS
					}  AS KEY64 
					APPEND 
						(
							( 
								SHAPE 
									{
									SELECT 	* 
									FROM 		DataOut834ST
									}  AS KEY1 
									APPEND 
										(
											{
											SELECT 	* 
											FROM 		DataOut834BGN
											}  AS KEY2 
											RELATE 
												'mapEmployersID' TO 'mapEmployersID'
										) AS KEY2,
										(
											{
											SELECT 	* 
											FROM 		DataOut834REF
											}  AS KEY3 
											RELATE 
												'mapEmployersID' TO 'mapEmployersID'
										) AS KEY3,
										(
											( 
												SHAPE 
													{
													SELECT 	* 
													FROM 		DataOut834N1
													}  AS KEY7 
													APPEND 
														(
															{
															SELECT	* 
															FROM 		DataOut834ACT
															}  AS KEY8 
																RELATE 
																	'mapEmployersID' TO 'mapEmployersID'
														) AS KEY8
											) AS KEY7 
											RELATE 
												'mapEmployersID' TO 'mapEmployersID'
										) AS KEY7,
										(
											( 
												SHAPE 
													{
													SELECT 	* 
													FROM 		DataOut834INS
													}  AS KEY9 
													APPEND 
														(
															{
															SELECT 	* 
															FROM 		DataOut834REF
															}  AS KEY10 
															RELATE 
																'mapEmployersID' TO 'mapEmployersID'
														) AS KEY10,
														(
															{
															SELECT 	* 
															FROM 	DataOut834REF
															}  AS KEY11 
															RELATE 
																'mapEmployersID' TO 'mapEmployersID'
														) AS KEY11
											) AS KEY9 
											RELATE 
												'mapEmployersID' TO 'mapEmployersID'
										) AS KEY9
							) AS KEY1 
							RELATE 
								'mapEmployersID' TO 'mapEmployersID'
						) AS KEY1
			) AS KEY64 
			RELATE 
				'mapJobsID' TO 'mapJobsID'
		) AS KEY64
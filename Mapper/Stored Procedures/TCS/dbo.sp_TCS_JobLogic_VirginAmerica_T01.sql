Create Procedure stage.sp_TCS_JobLogic_VirginAmerica_T01 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for Virgin America

	Inputs : ClientID
	JobID
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Gopala	 June 3, 2015 QC#202395

	History : 
			
	Notes :

	*******************************************************************/

	Declare @intError int
	Declare @varMessage varchar(255)
	Declare @varSPName varchar(50)

	Declare @varStoredProc varchar(200)
	Declare @varLogMsg varchar(500)
	Declare @vcRegValue varchar(255)

	/*
	Declare @intClientID int
	Declare @intJobID int
	Declare @intJobRunLogID int
	Declare @intTestMode int
	Declare @intAuditMode int
	Declare @intTrackChanges int

	SET @intClientID = 20019
	SET @intJobID = 1449
	SET @intJobRunLogID = -1
	SET @intTestMode = 1
	SET @intAuditMode = 0
	SET @intTrackChanges = 0
	*/
	
	Set @varStoredProc = 'sp_TCS_JobLogic_VirginAmerica_T01'

	Begin Try
	
	/****************************************************************** 
	  Update FMLA2 Report Group Mapping using Location code and Job Code
	******************************************************************/ 
	SET @varLogMsg = 'Update FMLA2 - Reporting Group' 

		UPDATE F2		-- Pilots
			SET ReportingGroup = 
				case
					when d.Field44 = 'SFO' then '000100'
					when d.Field44 = 'JFK' then '000101'
					when d.Field44 = 'LAX' then '000102'
					else '000103'
				end
		FROM DataIOTCSFMLA2 F2
				INNER JOIN DataIOGeneric_200 D
					on	F2.mapJobID = D.mapJobID
					and F2.mapClientID = d.mapClientID
					and f2.EmployeeID = d.Field2
		where f2.mapJobID = @intJobID
		and D.Field37 in ('210203', '210204', '210205', '210105', '210106', '210107')

		UPDATE F2		-- In flight crew
			SET ReportingGroup = 
		 		case		
					when d.Field44 = 'SFO' then '000200'
					when d.Field44 = 'JFK' then '000201'
					when d.Field44 = 'LAX' then '000202'
					else '000203'
				end
		FROM DataIOTCSFMLA2 F2
				INNER JOIN DataIOGeneric_200 D
					on	F2.mapJobID = D.mapJobID
					and F2.mapClientID = d.mapClientID
					and f2.EmployeeID = d.Field2
		where f2.mapJobID = @intJobID
		and D.Field37 in ('220202', '220205')

		UPDATE F2	--MX
			SET ReportingGroup = 
				case		
					when d.Field44 = 'AUS' then '000300'
					when d.Field44 = 'BOS' then '000303'
					when d.Field44 = 'CUN' then '000306'
					when d.Field44 = 'DAL' then '000309'
					when d.Field44 = 'DCA' then '000312'
					when d.Field44 = 'EWR' then '000315'
					when d.Field44 = 'FLL' then '000318'
					when d.Field44 = 'IAD' then '000321'
					when d.Field44 = 'JFK' then '000324'
					when d.Field44 = 'LAS' then '000327'
					when d.Field44 = 'LAX' then '000330'
					when d.Field44 = 'LGA' then '000333'
					when d.Field44 = 'MCO' then '000336'
					when d.Field44 = 'ORD' then '000339'
					when d.Field44 = 'PDX' then '000342'
					when d.Field44 = 'PSP' then '000345'
					when d.Field44 = 'PVR' then '000348'
					when d.Field44 = 'SAN' then '000351'
					when d.Field44 = 'SEA' then '000354'
					when d.Field44 = 'SFO' then '000357'
					when d.Field44 = 'SJD' then '000360'
					when d.Field44 = 'HNL' then '000363'
					when d.Field44 = 'OGG' then '000366'
				end
		FROM DataIOTCSFMLA2 F2
				INNER JOIN DataIOGeneric_200 D
					on	F2.mapJobID = D.mapJobID
					and F2.mapClientID = d.mapClientID
					and f2.EmployeeID = d.Field2
		where f2.mapJobID = @intJobID
		and D.Field37 in ('230204', '230416', '230417', '230418')

		UPDATE F2	--Guest Services
			SET ReportingGroup = 
				case		
					when d.Field44 = 'AUS' then '000301'
					when d.Field44 = 'BOS' then '000304'
					when d.Field44 = 'CUN' then '000307'
					when d.Field44 = 'DAL' then '000310'
					when d.Field44 = 'DCA' then '000313'
					when d.Field44 = 'EWR' then '000316'
					when d.Field44 = 'FLL' then '000319'
					when d.Field44 = 'IAD' then '000322'
					when d.Field44 = 'JFK' then '000325'
					when d.Field44 = 'LAS' then '000328'
					when d.Field44 = 'LAX' then '000331'
					when d.Field44 = 'LGA' then '000334'
					when d.Field44 = 'MCO' then '000337'
					when d.Field44 = 'ORD' then '000340'
					when d.Field44 = 'PDX' then '000343'
					when d.Field44 = 'PSP' then '000346'
					when d.Field44 = 'PVR' then '000349'
					when d.Field44 = 'SAN' then '000352'
					when d.Field44 = 'SEA' then '000355'
					when d.Field44 = 'SFO' then '000358'
					when d.Field44 = 'SJD' then '000361'
					when d.Field44 = 'HNL' then '000364'
					when d.Field44 = 'OGG' then '000367'
				end
		FROM DataIOTCSFMLA2 F2
				INNER JOIN DataIOGeneric_200 D
					on	F2.mapJobID = D.mapJobID
					and F2.mapClientID = d.mapClientID
					and f2.EmployeeID = d.Field2
		where f2.mapJobID = @intJobID
		and D.Field37 in ('300001', '240207', '240303', '240305', '240306', '240320', '240319','240321', 
		'240322', '240213', '240205', '240212', '240206', '240302', '240301')

		UPDATE F2	--All Others
			SET ReportingGroup = 
				case		
					when d.Field44 = 'AUS' then '000302'
					when d.Field44 = 'BOS' then '000305'
					when d.Field44 = 'CUN' then '000308'
					when d.Field44 = 'DAL' then '000311'
					when d.Field44 = 'DCA' then '000314'
					when d.Field44 = 'EWR' then '000317'
					when d.Field44 = 'FLL' then '000320'
					when d.Field44 = 'IAD' then '000323'
					when d.Field44 = 'JFK' then '000326'
					when d.Field44 = 'LAS' then '000329'
					when d.Field44 = 'LAX' then '000332'
					when d.Field44 = 'LGA' then '000335'
					when d.Field44 = 'MCO' then '000338'
					when d.Field44 = 'ORD' then '000341'
					when d.Field44 = 'PDX' then '000344'
					when d.Field44 = 'PSP' then '000347'
					when d.Field44 = 'PVR' then '000350'
					when d.Field44 = 'SAN' then '000353'
					when d.Field44 = 'SEA' then '000356'
					when d.Field44 = 'SFO' then '000359'
					when d.Field44 = 'SJD' then '000362'
					when d.Field44 = 'HNL' then '000365'
					when d.Field44 = 'OGG' then '000368'
				end
		FROM DataIOTCSFMLA2 F2
				INNER JOIN DataIOGeneric_200 D
					on	F2.mapJobID = D.mapJobID
					and F2.mapClientID = d.mapClientID
					and f2.EmployeeID = d.Field2
		where f2.mapJobID = @intJobID
		and D.Field37 not in ('210203', '210204', '210205', '210105', '210106', '210107',  '220202', 
		   '220205', '230204', '230416', '230417', '230418', '300001', '240207', '240303', '240305', 
		   '240306', '240320', '240319', '240321', '240322', '240213', '240205', '240212', '240206', 
		   '240302', '240301')

		UPDATE F2		-- HDQ
			SET ReportingGroup = '000400'
		FROM DataIOTCSFMLA2 F2
				INNER JOIN DataIOGeneric_200 D
					on	F2.mapJobID = D.mapJobID
					and F2.mapClientID = d.mapClientID
					and f2.EmployeeID = d.Field2
					and d.Field44 IN ('HDQ', 'RMT', 'RMTFL')
		where f2.mapJobID = @intJobID
		and D.Field37 NOT IN ('210203', '210204', '210205', '210105', '210106', '210107', '220202', '220205')

		UPDATE F2	--All Other
			SET ReportingGroup = '000500'
		FROM DataIOTCSFMLA2 F2
		where f2.mapJobID = @intJobID
		and ReportingGroup is NULL
			
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	
	/****************************************************************** 
	  Insert Coverage record Mapping 
	******************************************************************/ 

	SET @varLogMsg = 'Insert Coverage - Products' 

	-- 0008 - Work state Code = NY
	INSERT INTO DataIOTCSCoverage
	(
		 mapJobID
		,mapJobRunLogID
		,mapDirectionFlag
		,mapSystemID
		,mapClientID
		,RecordType
		,CustomerNumber
		,EmployeeID
		,Product
	)
	 
	SELECT DISTINCT 
		 @IntJobID
		,@IntJobRunLogID
		,0
		,@IntSystemID
		,@IntClientID
		,'03'
		,me.SourceExternalID
		,C.Field2
		,'0008'
	From DataIOGeneric_200 C INNER JOIN mapEmployers me
		ON me.mapEmployersID = C.mapClientID
		AND C.Field27 = 'NY' 
	Where MapJobID = @intJobID
	AND ((C.Field18 = 'A')
	OR  (C.Field18 = 'T' AND DATEDIFF(m, cast(C.Field19 as datetime), GETDATE()) < 6))	--6 months
	
	-- 0469 -  Job code 210203, 210204,210205, 210105, 210106 or 210107
	INSERT INTO DataIOTCSCoverage
	(
		 mapJobID
		,mapJobRunLogID
		,mapDirectionFlag
		,mapSystemID
		,mapClientID
		,RecordType
		,CustomerNumber
		,EmployeeID
		,Product
	)
	 
	SELECT DISTINCT 
		 @IntJobID
		,@IntJobRunLogID
		,0
		,@IntSystemID
		,@IntClientID
		,'03'
		,me.SourceExternalID
		,C.Field2
		,'0469'
	From DataIOGeneric_200 C INNER JOIN mapEmployers me
		ON me.mapEmployersID = C.mapClientID
		AND C.Field37 in ('210203', '210204', '210205', '210105', '210106', '210107') 
	Where MapJobID = @intJobID
	AND ((C.Field18 = 'A')
	OR  (C.Field18 = 'T' AND DATEDIFF(m, cast(C.Field19 as datetime), GETDATE()) < 6))	--6 months

	-- 0031 - If Job code NOT EQUAL to Job Code 210203, 210204,210205, 210105, 210106 or 210107 (Pilots) 
	-- and STD Coverage Effective Date is populated
	INSERT INTO DataIOTCSCoverage
	(
		 mapJobID
		,mapJobRunLogID
		,mapDirectionFlag
		,mapSystemID
		,mapClientID
		,RecordType
		,CustomerNumber
		,EmployeeID
		,Product
	)
	 
	SELECT DISTINCT 
		 @IntJobID
		,@IntJobRunLogID
		,0
		,@IntSystemID
		,@IntClientID
		,'03'
		,me.SourceExternalID
		,C.Field2
		,'0031'
	From DataIOGeneric_200 C INNER JOIN mapEmployers me
		ON me.mapEmployersID = C.mapClientID
		AND C.Field37 NOT IN ('210203', '210204', '210205', '210105', '210106', '210107') 
		and C.Field64 IS NOT NULL
	Where MapJobID = @intJobID
	AND ((C.Field18 = 'A')
	OR  (C.Field18 = 'T' AND DATEDIFF(m, cast(C.Field19 as datetime), GETDATE()) < 6))	--6 months

	-- 0015 - If LTD Coverage Effective Date is populated create 03 record for FILTD 0015
	INSERT INTO DataIOTCSCoverage
	(
		 mapJobID
		,mapJobRunLogID
		,mapDirectionFlag
		,mapSystemID
		,mapClientID
		,RecordType
		,CustomerNumber
		,EmployeeID
		,Product
	)
	 
	SELECT DISTINCT 
		 @IntJobID
		,@IntJobRunLogID
		,0
		,@IntSystemID
		,@IntClientID
		,'03'
		,me.SourceExternalID
		,C.Field2
		,'0015'
	From DataIOGeneric_200 C INNER JOIN mapEmployers me
		ON me.mapEmployersID = C.mapClientID
		and C.Field67 IS NOT NULL
	Where MapJobID = @intJobID
	AND ((C.Field18 = 'A')
	OR  (C.Field18 = 'T' AND DATEDIFF(m, cast(C.Field19 as datetime), GETDATE()) < 6))	--6 months

	-- 0045 - If LTD Coverage Effective Date is populated create 03 record for Hawaii TDI 0045
	INSERT INTO DataIOTCSCoverage
	(
		 mapJobID
		,mapJobRunLogID
		,mapDirectionFlag
		,mapSystemID
		,mapClientID
		,RecordType
		,CustomerNumber
		,EmployeeID
		,Product
	)
	 
	SELECT DISTINCT 
		 @IntJobID
		,@IntJobRunLogID
		,0
		,@IntSystemID
		,@IntClientID
		,'03'
		,me.SourceExternalID
		,C.Field2
		,'0045'
	From DataIOGeneric_200 C INNER JOIN mapEmployers me
		ON me.mapEmployersID = C.mapClientID
		and C.Field67 IS NOT NULL
	Where MapJobID = @intJobID
	AND (C.Field27 = 'HI')
	AND ((C.Field18 = 'A')
	OR  (C.Field18 = 'T' AND DATEDIFF(m, cast(C.Field19 as datetime), GETDATE()) < 6))	--6 months

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 


	/****************************************************************** 
	  Update Coverage record Mapping 
	******************************************************************/ 
	SET @varLogMsg = 'Update Coverage - Policy, Divisione etc.' 
	
		UPDATE C		-- Pilots (Product 0469)
			SET 
				Policy = '00407397',
				Division = CASE 
						WHEN D.Field44 = 'SFO' THEN '0100'
						WHEN D.Field44 = 'JFK' THEN '0101'
						WHEN D.Field44 = 'LAX' THEN '0102'
						ELSE '0103'
					   END,
				EffectiveDateofEmployeeCoverage = 
					convert(varchar,(dbo.mapMaxDate(cast('07/01/2015' as datetime), ISNULL(CAST(Field21 as datetime), CAST(Field20 as datetime)))),112),
			 	CoverageTerminationDate = NULL,
--					SUBSTRING(Field65,5,2) + '/' + SUBSTRING(Field65,7,2) + '/' + SUBSTRING(Field65,1,4),
				PolicyEligibilityGroupClass = '001',
				Earnings = RIGHT(REPLICATE('0', 12) + CONVERT(varchar, ISNULL(D.Field25 / 52, 0)), 8),
				EarningsPeriod = 'WK',
				Choice = '01',
				EmployeePostTaxContribution = '000000'
		FROM DataIOTCSCoverage C
				INNER JOIN DataIOGeneric_200 D
					on  C.mapJobID = D.mapJobID
					and C.mapClientID = d.mapClientID
					and C.EmployeeID = d.Field2
					and C.Product = '0469'
		where C.mapJobID = @intJobID

		UPDATE C		-- Format Date (Product 0469)
			SET 
				EffectiveDateofEmployeeCoverage = 
					SUBSTRING(EffectiveDateofEmployeeCoverage,5,2) + '/' + SUBSTRING(EffectiveDateofEmployeeCoverage,7,2) + '/' + SUBSTRING(EffectiveDateofEmployeeCoverage,1,4)
		FROM DataIOTCSCoverage C
		where C.mapJobID = @intJobID
		and C.Product = '0469'


/*------------------------------------------------------------------------------------------*/	
/*------------------------------------------------------------------------------------------*/	

		UPDATE C		-- Pilots (Product 0008)
			SET 
				Policy = '00407398',
				EffectiveDateofEmployeeCoverage = 
					convert(varchar,(dbo.mapMaxDate(cast('07/01/2015' as datetime), ISNULL(CAST(Field21 as datetime), CAST(Field20 as datetime)))),112),
			 	CoverageTerminationDate = NULL,
--					SUBSTRING(Field65,5,2) + '/' + SUBSTRING(Field65,7,2) + '/' + SUBSTRING(Field65,1,4),
				Earnings = '00000000',
				EarningsPeriod = 'WK',
				Choice = '01',
				EmployeePostTaxContribution = '099990'
		FROM DataIOTCSCoverage C
				INNER JOIN DataIOGeneric_200 D
					on  C.mapJobID = D.mapJobID
					and C.mapClientID = d.mapClientID
					and C.EmployeeID = d.Field2
					and C.Product = '0008'
		where C.mapJobID = @intJobID

		UPDATE C		-- (Product 0008)
			SET 
				Choice = '01',
				EmployeePostTaxContribution = '099990'
		FROM DataIOTCSCoverage C
				INNER JOIN DataIOGeneric_200 D
					on  C.mapJobID = D.mapJobID
					and C.mapClientID = d.mapClientID
					and C.EmployeeID = d.Field2
					and C.Product = '0008'
		where C.mapJobID = @intJobID
		
		UPDATE C		-- Division. Pilots (Product 0008)
			SET 
				Division = CASE 
						WHEN D.Field44 = 'JFK' THEN '0101'
						ELSE '0103'
					   END,
				PolicyEligibilityGroupClass = '001'
		FROM DataIOTCSCoverage C
				INNER JOIN DataIOGeneric_200 D
					on  C.mapJobID = D.mapJobID
					and C.mapClientID = d.mapClientID
					and C.EmployeeID = d.Field2
					and C.Product = '0008'
					AND D.Field37 in ('210203', '210204', '210205', '210105', '210106', '210107') 
		where C.mapJobID = @intJobID
		
		UPDATE C		-- Division. In flight crew (Product 0008)
			SET 
				Division = CASE 
						WHEN D.Field44 = 'JFK' THEN '0201'
						ELSE '0203'
					   END,
				PolicyEligibilityGroupClass = '002'
		FROM DataIOTCSCoverage C
				INNER JOIN DataIOGeneric_200 D
					on  C.mapJobID = D.mapJobID
					and C.mapClientID = d.mapClientID
					and C.EmployeeID = d.Field2
					and C.Product = '0008'
					AND D.Field37 in ('220202', '220205')
		where C.mapJobID = @intJobID
		
		UPDATE C		-- Division. Airport (Product 0008) - MX
			SET 
				Division = CASE 
						WHEN D.Field44 = 'JFK' THEN '0324'
						WHEN D.Field44 = 'LGA' THEN '0333'
					   END,
				PolicyEligibilityGroupClass = '003'
		FROM DataIOTCSCoverage C
				INNER JOIN DataIOGeneric_200 D
					on  C.mapJobID = D.mapJobID
					and C.mapClientID = d.mapClientID
					and C.EmployeeID = d.Field2
					and C.Product = '0008'
					AND D.Field37 in ('230204', '230416', '230417', '230418')
		where C.mapJobID = @intJobID
		
		UPDATE C		-- Division. Airport (Product 0008) - Guest Services
			SET 
				Division = CASE 
						WHEN D.Field44 = 'JFK' THEN '0325'
						WHEN D.Field44 = 'LGA' THEN '0334'
					   END,
				PolicyEligibilityGroupClass = '003'
		FROM DataIOTCSCoverage C
				INNER JOIN DataIOGeneric_200 D
					on  C.mapJobID = D.mapJobID
					and C.mapClientID = d.mapClientID
					and C.EmployeeID = d.Field2
					and C.Product = '0008'
					AND D.Field37 in ('300001', '240207', '240303', '240305', '240306', '240320', '240319','240321', 
		'240322', '240213', '240205', '240212', '240206', '240302', '240301')
		where C.mapJobID = @intJobID

		UPDATE C		-- Division. Airport (Product 0008) - All Others
			SET 
				Division = CASE 
						WHEN D.Field44 = 'JFK' THEN '0326'
						WHEN D.Field44 = 'LGA' THEN '0335'
						WHEN D.Field44 = 'HDQ' THEN '0400'
						ELSE '0500'
					   END,
				PolicyEligibilityGroupClass = CASE 
						WHEN D.Field44 = 'JFK' THEN '003'
						WHEN D.Field44 = 'LGA' THEN '003'
						WHEN D.Field44 = 'HDQ' THEN '004'
						ELSE '005'
					   END
		FROM DataIOTCSCoverage C
				INNER JOIN DataIOGeneric_200 D
					on  C.mapJobID = D.mapJobID
					and C.mapClientID = d.mapClientID
					and C.EmployeeID = d.Field2
					and C.Product = '0008'
					and C.Division is NULL
					AND D.Field37 not in ('300001', '240207', '240303', '240305', '240306', '240320', '240319','240321', 
		'240322', '240213', '240205', '240212', '240206', '240302', '240301')
		where C.mapJobID = @intJobID

		UPDATE C		-- Division. Airport (Product 0008) - HDQ
			SET 
				Division = '0400',
				PolicyEligibilityGroupClass = '004'
		FROM DataIOTCSCoverage C
				INNER JOIN DataIOGeneric_200 D
					on  C.mapJobID = D.mapJobID
					and C.mapClientID = d.mapClientID
					and C.EmployeeID = d.Field2
					and C.Product = '0008'
					and D.Field44 IN ('HDQ', 'RMT', 'RMTFL')
					AND D.Field37 not in ('210203', '210204', '210205', '210105', '210106', '210107', '220202', '220205') 
		where C.mapJobID = @intJobID

		UPDATE C		-- Format Date (Product 0008)
			SET 
				EffectiveDateofEmployeeCoverage = 
					SUBSTRING(EffectiveDateofEmployeeCoverage,5,2) + '/' + SUBSTRING(EffectiveDateofEmployeeCoverage,7,2) + '/' + SUBSTRING(EffectiveDateofEmployeeCoverage,1,4)
		FROM DataIOTCSCoverage C
		where C.mapJobID = @intJobID
		and C.Product = '0008'
/*------------------------------------------------------------------------------------------*/	
		UPDATE C	-- All others
			SET 	
				Division = '0500',		
				PolicyEligibilityGroupClass = '005'
		FROM DataIOTCSCoverage C
				INNER JOIN DataIOGeneric_200 D
					on	C.mapJobID = D.mapJobID
					and C.mapClientID = d.mapClientID
					and C.EmployeeID = d.Field2
					AND C.Product = '0008'
					AND C.Division IS NULL
		where C.mapJobID = @intJobID
/*------------------------------------------------------------------------------------------*/	
/*------------------------------------------------------------------------------------------*/	

		UPDATE C		--  (Product 0031)
			SET 
				Policy = '00407396',
				EffectiveDateofEmployeeCoverage = 
					convert(varchar,(dbo.mapMaxDate(cast('07/01/2015' as datetime), CAST(Field64 as datetime))),112),
--					SUBSTRING(Field64,5,2) + '/' + SUBSTRING(Field64,7,2) + '/' + SUBSTRING(Field64,1,4),
			 	CoverageTerminationDate = 
					SUBSTRING(Field65,5,2) + '/' + SUBSTRING(Field65,7,2) + '/' + SUBSTRING(Field65,1,4),
				Earnings = RIGHT(REPLICATE('0', 12) + CONVERT(varchar, ISNULL(D.Field25 / 52, 0)), 8),
				EarningsPeriod = 'WK',
				Choice = '01',
				EmployeePostTaxContribution = '100000'
		FROM DataIOTCSCoverage C
				INNER JOIN DataIOGeneric_200 D
					on  C.mapJobID = D.mapJobID
					and C.mapClientID = d.mapClientID
					and C.EmployeeID = d.Field2
					and C.Product = '0031'
		where C.mapJobID = @intJobID

		UPDATE C		-- In Flight Crew (Product 0031)
			SET 
				Division = CASE 
								WHEN D.Field44 = 'SFO' THEN '0200'
								WHEN D.Field44 = 'JFK' THEN '0201'
								WHEN D.Field44 = 'LAX' THEN '0202'
								ELSE '0203'
							END,
				PolicyEligibilityGroupClass = '002'
		FROM DataIOTCSCoverage C
				INNER JOIN DataIOGeneric_200 D
					on	C.mapJobID = D.mapJobID
					and C.mapClientID = d.mapClientID
					and C.EmployeeID = d.Field2
					and C.Product = '0031'
		where C.mapJobID = @intJobID
		and D.Field37 in ('220202', '220205')
/*------------------------------------------------------------------------------------------*/	
		UPDATE C	--MX
			SET 	
				Division = 
				case		
					when d.Field44 = 'AUS' then '0300'
					when d.Field44 = 'BOS' then '0303'
					when d.Field44 = 'CUN' then '0306'
					when d.Field44 = 'DAL' then '0309'
					when d.Field44 = 'DCA' then '0312'
					when d.Field44 = 'EWR' then '0315'
					when d.Field44 = 'FLL' then '0318'
					when d.Field44 = 'IAD' then '0321'
					when d.Field44 = 'JFK' then '0324'
					when d.Field44 = 'LAS' then '0327'
					when d.Field44 = 'LAX' then '0330'
					when d.Field44 = 'LGA' then '0333'
					when d.Field44 = 'MCO' then '0336'
					when d.Field44 = 'ORD' then '0339'
					when d.Field44 = 'PDX' then '0342'
					when d.Field44 = 'PSP' then '0345'
					when d.Field44 = 'PVR' then '0348'
					when d.Field44 = 'SAN' then '0351'
					when d.Field44 = 'SEA' then '0354'
					when d.Field44 = 'SFO' then '0357'
					when d.Field44 = 'SJD' then '0360'
					when d.Field44 = 'HNL' then '0363'
					when d.Field44 = 'OGG' then '0366'
				end,
				PolicyEligibilityGroupClass = '003'
		FROM DataIOTCSCoverage C
				INNER JOIN DataIOGeneric_200 D
					on	C.mapJobID = D.mapJobID
					and C.mapClientID = d.mapClientID
					and C.EmployeeID = d.Field2
					AND C.Product = '0031'

		where C.mapJobID = @intJobID
		and D.Field37 in ('230204', '230416', '230417', '230418')
/*------------------------------------------------------------------------------------------*/	
		UPDATE C	--Guest Services
			SET 	
				Division = 		
				case		
					when d.Field44 = 'AUS' then '0301'
					when d.Field44 = 'BOS' then '0304'
					when d.Field44 = 'CUN' then '0307'
					when d.Field44 = 'DAL' then '0310'
					when d.Field44 = 'DCA' then '0313'
					when d.Field44 = 'EWR' then '0316'
					when d.Field44 = 'FLL' then '0319'
					when d.Field44 = 'IAD' then '0322'
					when d.Field44 = 'JFK' then '0325'
					when d.Field44 = 'LAS' then '0328'
					when d.Field44 = 'LAX' then '0331'
					when d.Field44 = 'LGA' then '0334'
					when d.Field44 = 'MCO' then '0337'
					when d.Field44 = 'ORD' then '0340'
					when d.Field44 = 'PDX' then '0343'
					when d.Field44 = 'PSP' then '0346'
					when d.Field44 = 'PVR' then '0349'
					when d.Field44 = 'SAN' then '0352'
					when d.Field44 = 'SEA' then '0355'
					when d.Field44 = 'SFO' then '0358'
					when d.Field44 = 'SJD' then '0361'
					when d.Field44 = 'HNL' then '0364'
					when d.Field44 = 'OGG' then '0367'
				end,
				PolicyEligibilityGroupClass = '003'
		FROM DataIOTCSCoverage C
				INNER JOIN DataIOGeneric_200 D
					on	C.mapJobID = D.mapJobID
					and C.mapClientID = d.mapClientID
					and C.EmployeeID = d.Field2
					AND C.Product = '0031'
		where C.mapJobID = @intJobID
		and D.Field37 in ('300001', '240207', '240303', '240305', '240306', '240320', '240319','240321', 
		'240322', '240213', '240205', '240212', '240206', '240302', '240301')
/*------------------------------------------------------------------------------------------*/	
		UPDATE C	--All Others
			SET 	
				Division = 		
				case		
					when d.Field44 = 'AUS' then '0302'
					when d.Field44 = 'BOS' then '0305'
					when d.Field44 = 'CUN' then '0308'
					when d.Field44 = 'DAL' then '0311'
					when d.Field44 = 'DCA' then '0314'
					when d.Field44 = 'EWR' then '0317'
					when d.Field44 = 'FLL' then '0320'
					when d.Field44 = 'IAD' then '0323'
					when d.Field44 = 'JFK' then '0326'
					when d.Field44 = 'LAS' then '0329'
					when d.Field44 = 'LAX' then '0332'
					when d.Field44 = 'LGA' then '0335'
					when d.Field44 = 'MCO' then '0338'
					when d.Field44 = 'ORD' then '0341'
					when d.Field44 = 'PDX' then '0344'
					when d.Field44 = 'PSP' then '0347'
					when d.Field44 = 'PVR' then '0350'
					when d.Field44 = 'SAN' then '0353'
					when d.Field44 = 'SEA' then '0356'
					when d.Field44 = 'SFO' then '0359'
					when d.Field44 = 'SJD' then '0362'
					when d.Field44 = 'HNL' then '0365'
					when d.Field44 = 'OGG' then '0368'
				end,
				PolicyEligibilityGroupClass = '003'
		FROM DataIOTCSCoverage C
				INNER JOIN DataIOGeneric_200 D
					on	C.mapJobID = D.mapJobID
					and C.mapClientID = d.mapClientID
					and C.EmployeeID = d.Field2
					AND C.Product = '0031'
		where C.mapJobID = @intJobID
		and D.Field37 not in ('210203', '210204', '210205', '210105', '210106', '210107',  '220202', 
		   '220205', '230204', '230416', '230417', '230418', '300001', '240207', '240303', '240305', 
		   '240306', '240320', '240319', '240321', '240322', '240213', '240205', '240212', '240206', 
		   '240302', '240301')
/*------------------------------------------------------------------------------------------*/	

		UPDATE C	--HQ
			SET 	
				Division = '0400',		
				PolicyEligibilityGroupClass = '004'
		FROM DataIOTCSCoverage C
				INNER JOIN DataIOGeneric_200 D
					on	C.mapJobID = D.mapJobID
					and C.mapClientID = d.mapClientID
					and C.EmployeeID = d.Field2
					and d.Field44 IN ('HDQ', 'RMT', 'RMTFL')
					AND C.Product = '0031'
					AND D.Field37 not in ('210203', '210204', '210205', '210105', '210106', '210107', '220202', '220205') 
		where C.mapJobID = @intJobID

		UPDATE C	--Other
			SET 	
				Division = '0500',		
				PolicyEligibilityGroupClass = '004'
		FROM DataIOTCSCoverage C
				INNER JOIN DataIOGeneric_200 D
					on  C.mapJobID = D.mapJobID
					and C.mapClientID = d.mapClientID
					and C.EmployeeID = d.Field2
					AND C.Product = '0031'

		where C.mapJobID = @intJobID
		and C.PolicyEligibilityGroupClass IS NULL

		UPDATE C		-- UnMapped Divisions
			SET Division = '0500' 
		FROM DataIOTCSCoverage C
				INNER JOIN DataIOGeneric_200 D
					on  C.mapJobID = D.mapJobID
					and C.mapClientID = d.mapClientID
					and C.EmployeeID = d.Field2
					AND C.Product = '0031'
		where C.mapJobID = @intJobID
		AND C.Division IS NULL
		
	
		UPDATE C		-- Format Date (Product 0031)
			SET 
				EffectiveDateofEmployeeCoverage = 
					SUBSTRING(EffectiveDateofEmployeeCoverage,5,2) + '/' + SUBSTRING(EffectiveDateofEmployeeCoverage,7,2) + '/' + SUBSTRING(EffectiveDateofEmployeeCoverage,1,4)
		FROM DataIOTCSCoverage C
		where C.mapJobID = @intJobID
		and C.Product = '0031'
	
/*------------------------------------------------------------------------------------------*/	
/*------------------------------------------------------------------------------------------*/	

		UPDATE C		-- (Product 0015)
			SET 
				Policy = '00407396',
				EmployeePostTaxContribution = '000000',
				EffectiveDateofEmployeeCoverage = 
					convert(varchar,(dbo.mapMaxDate(cast('07/01/2015' as datetime), CAST(Field67 as datetime))),112),
--					SUBSTRING(Field67,5,2) + '/' + SUBSTRING(Field67,7,2) + '/' + SUBSTRING(Field67,1,4),
			 	CoverageTerminationDate = 
					SUBSTRING(Field68,5,2) + '/' + SUBSTRING(Field68,7,2) + '/' + SUBSTRING(Field68,1,4),
				Earnings = RIGHT(REPLICATE('0', 12) + CONVERT(varchar, ISNULL(D.Field25 / 12, 0)), 8),
				EarningsPeriod = 'MO',
				Choice = '01'
		FROM DataIOTCSCoverage C
				INNER JOIN DataIOGeneric_200 D
					on  C.mapJobID = D.mapJobID
					and C.mapClientID = d.mapClientID
					and C.EmployeeID = d.Field2
					and C.Product = '0015'
		where C.mapJobID = @intJobID
/*------------------------------------------------------------------------------------------*/	
		UPDATE C		-- Pilots (Product 0015)
			SET 
				Division = 		
				case		
					when d.Field44 = 'SFO' then '0100'
					when d.Field44 = 'JFK' then '0101'
					when d.Field44 = 'LAX' then '0102'
					else '0103'	
				end,
				PolicyEligibilityGroupClass = '001'
		FROM DataIOTCSCoverage C
				INNER JOIN DataIOGeneric_200 D
					on  C.mapJobID = D.mapJobID
					and C.mapClientID = d.mapClientID
					and C.EmployeeID = d.Field2
					and C.Product = '0015'
					AND D.Field37 in ('210203', '210204', '210205', '210105', '210106', '210107') 
		where C.mapJobID = @intJobID
/*------------------------------------------------------------------------------------------*/	
		UPDATE C		-- In flight crew (Product 0015)
			SET 
				Division = 		
				case		
					when d.Field44 = 'SFO' then '0200'
					when d.Field44 = 'JFK' then '0201'
					when d.Field44 = 'LAX' then '0202'
					else '0203'	
				end,
				PolicyEligibilityGroupClass = '002'
		FROM DataIOTCSCoverage C
				INNER JOIN DataIOGeneric_200 D
					on  C.mapJobID = D.mapJobID
					and C.mapClientID = d.mapClientID
					and C.EmployeeID = d.Field2
					and C.Product = '0015'
					and D.Field37 in ('220202', '220205')
		where C.mapJobID = @intJobID
/*------------------------------------------------------------------------------------------*/	
		UPDATE C	--MX
			SET 	
				Division = 
				case		
					when d.Field44 = 'AUS' then '0300'
					when d.Field44 = 'BOS' then '0303'
					when d.Field44 = 'CUN' then '0306'
					when d.Field44 = 'DAL' then '0309'
					when d.Field44 = 'DCA' then '0312'
					when d.Field44 = 'EWR' then '0315'
					when d.Field44 = 'FLL' then '0318'
					when d.Field44 = 'IAD' then '0321'
					when d.Field44 = 'JFK' then '0324'
					when d.Field44 = 'LAS' then '0327'
					when d.Field44 = 'LAX' then '0330'
					when d.Field44 = 'LGA' then '0333'
					when d.Field44 = 'MCO' then '0336'
					when d.Field44 = 'ORD' then '0339'
					when d.Field44 = 'PDX' then '0342'
					when d.Field44 = 'PSP' then '0345'
					when d.Field44 = 'PVR' then '0348'
					when d.Field44 = 'SAN' then '0351'
					when d.Field44 = 'SEA' then '0354'
					when d.Field44 = 'SFO' then '0357'
					when d.Field44 = 'SJD' then '0360'
					when d.Field44 = 'HNL' then '0363'
					when d.Field44 = 'OGG' then '0366'
				end,
				PolicyEligibilityGroupClass = '003'
		FROM DataIOTCSCoverage C
				INNER JOIN DataIOGeneric_200 D
					on	C.mapJobID = D.mapJobID
					and C.mapClientID = d.mapClientID
					and C.EmployeeID = d.Field2
					AND C.Product = '0015'
					and D.Field37 in ('230204', '230416', '230417', '230418')
		where C.mapJobID = @intJobID
/*------------------------------------------------------------------------------------------*/	
		UPDATE C	--Guest Services
			SET 	
				Division = 		
				case		
					when d.Field44 = 'AUS' then '0301'
					when d.Field44 = 'BOS' then '0304'
					when d.Field44 = 'CUN' then '0307'
					when d.Field44 = 'DAL' then '0310'
					when d.Field44 = 'DCA' then '0313'
					when d.Field44 = 'EWR' then '0316'
					when d.Field44 = 'FLL' then '0319'
					when d.Field44 = 'IAD' then '0322'
					when d.Field44 = 'JFK' then '0325'
					when d.Field44 = 'LAS' then '0328'
					when d.Field44 = 'LAX' then '0331'
					when d.Field44 = 'LGA' then '0334'
					when d.Field44 = 'MCO' then '0337'
					when d.Field44 = 'ORD' then '0340'
					when d.Field44 = 'PDX' then '0343'
					when d.Field44 = 'PSP' then '0346'
					when d.Field44 = 'PVR' then '0349'
					when d.Field44 = 'SAN' then '0352'
					when d.Field44 = 'SEA' then '0355'
					when d.Field44 = 'SFO' then '0358'
					when d.Field44 = 'SJD' then '0361'
					when d.Field44 = 'HNL' then '0364'
					when d.Field44 = 'OGG' then '0367'
				end,
				PolicyEligibilityGroupClass = '003'
		FROM DataIOTCSCoverage C
				INNER JOIN DataIOGeneric_200 D
					on	C.mapJobID = D.mapJobID
					and C.mapClientID = d.mapClientID
					and C.EmployeeID = d.Field2
					AND C.Product = '0015'
		where C.mapJobID = @intJobID
		and D.Field37 in ('300001', '240207', '240303', '240305', '240306', '240320', '240319','240321', 
		'240322', '240213', '240205', '240212', '240206', '240302', '240301')
/*------------------------------------------------------------------------------------------*/	
		UPDATE C	--All Others
			SET 	
				Division = 		
				case		
					when d.Field44 = 'AUS' then '0302'
					when d.Field44 = 'BOS' then '0305'
					when d.Field44 = 'CUN' then '0308'
					when d.Field44 = 'DAL' then '0311'
					when d.Field44 = 'DCA' then '0314'
					when d.Field44 = 'EWR' then '0317'
					when d.Field44 = 'FLL' then '0320'
					when d.Field44 = 'IAD' then '0323'
					when d.Field44 = 'JFK' then '0326'
					when d.Field44 = 'LAS' then '0329'
					when d.Field44 = 'LAX' then '0332'
					when d.Field44 = 'LGA' then '0335'
					when d.Field44 = 'MCO' then '0338'
					when d.Field44 = 'ORD' then '0341'
					when d.Field44 = 'PDX' then '0344'
					when d.Field44 = 'PSP' then '0347'
					when d.Field44 = 'PVR' then '0350'
					when d.Field44 = 'SAN' then '0353'
					when d.Field44 = 'SEA' then '0356'
					when d.Field44 = 'SFO' then '0359'
					when d.Field44 = 'SJD' then '0362'
					when d.Field44 = 'HNL' then '0365'
					when d.Field44 = 'OGG' then '0368'
				end,
				PolicyEligibilityGroupClass = '003'
		FROM DataIOTCSCoverage C
				INNER JOIN DataIOGeneric_200 D
					on	C.mapJobID = D.mapJobID
					and C.mapClientID = d.mapClientID
					and C.EmployeeID = d.Field2
					AND C.Product = '0015'
		where C.mapJobID = @intJobID
		and D.Field37 not in ('210203', '210204', '210205', '210105', '210106', '210107',  '220202', 
		   '220205', '230204', '230416', '230417', '230418', '300001', '240207', '240303', '240305', 
		   '240306', '240320', '240319', '240321', '240322', '240213', '240205', '240212', '240206', 
		   '240302', '240301')
/*------------------------------------------------------------------------------------------*/	
		UPDATE C		-- HDQ (Product 0015)
			SET 
				Division = '0400',		
				PolicyEligibilityGroupClass = '004'
		FROM DataIOTCSCoverage C
				INNER JOIN DataIOGeneric_200 D
					on  C.mapJobID = D.mapJobID
					and C.mapClientID = d.mapClientID
					and C.EmployeeID = d.Field2
					and C.Product = '0015'
					AND D.Field44 IN ('HDQ', 'RMT', 'RMTFL')
					AND D.Field37 not in ('210203', '210204', '210205', '210105', '210106', '210107', '220202', '220205') 
		where C.mapJobID = @intJobID
/*------------------------------------------------------------------------------------------*/	
		UPDATE C	-- All others
			SET 	
				Division = '0500',		
				PolicyEligibilityGroupClass = '005'
		FROM DataIOTCSCoverage C
				INNER JOIN DataIOGeneric_200 D
					on	C.mapJobID = D.mapJobID
					and C.mapClientID = d.mapClientID
					and C.EmployeeID = d.Field2
					AND C.Product = '0015'
					AND C.Division IS NULL
		where C.mapJobID = @intJobID

		UPDATE C		-- Format Date (Product 0015)
			SET 
				EffectiveDateofEmployeeCoverage = 
					SUBSTRING(EffectiveDateofEmployeeCoverage,5,2) + '/' + SUBSTRING(EffectiveDateofEmployeeCoverage,7,2) + '/' + SUBSTRING(EffectiveDateofEmployeeCoverage,1,4)
		FROM DataIOTCSCoverage C
		where C.mapJobID = @intJobID
		and C.Product = '0015'

/*------------------------------------------------------------------------------------------*/	
/*------------------------------------------------------------------------------------------*/	

		UPDATE C		-- (Product 0045)
			SET 
				Policy = '00409992',
				EmployeePostTaxContribution = '000000',
				EffectiveDateofEmployeeCoverage = 
					convert(varchar,(dbo.mapMaxDate(cast('07/05/2015' as datetime), CAST(Field67 as datetime))),112),
--					SUBSTRING(Field67,5,2) + '/' + SUBSTRING(Field67,7,2) + '/' + SUBSTRING(Field67,1,4),
			 	CoverageTerminationDate = 
					SUBSTRING(Field68,5,2) + '/' + SUBSTRING(Field68,7,2) + '/' + SUBSTRING(Field68,1,4),
				Earnings = RIGHT(REPLICATE('0', 12) + CONVERT(varchar, ISNULL(D.Field25 / 12, 0)), 8),
				EarningsPeriod = 'WK',
				Choice = '01'
		FROM DataIOTCSCoverage C
				INNER JOIN DataIOGeneric_200 D
					on  C.mapJobID = D.mapJobID
					and C.mapClientID = d.mapClientID
					and C.EmployeeID = d.Field2
					and C.Product = '0045'
		where C.mapJobID = @intJobID
/*------------------------------------------------------------------------------------------*/	

		UPDATE C	--MX
			SET 	
				Division = 
				case		
					when d.Field44 = 'HNL' then '0363'
					when d.Field44 = 'OGG' then '0366'
				end,
				PolicyEligibilityGroupClass = '003'
		FROM DataIOTCSCoverage C
				INNER JOIN DataIOGeneric_200 D
					on	C.mapJobID = D.mapJobID
					and C.mapClientID = d.mapClientID
					and C.EmployeeID = d.Field2
					AND C.Product = '0045'
					and D.Field37 in ('230204', '230416', '230417', '230418')
		where C.mapJobID = @intJobID
/*------------------------------------------------------------------------------------------*/	

		UPDATE C	--Guest Services
			SET 	
				Division = 		
				case		
					when d.Field44 = 'HNL' then '0364'
					when d.Field44 = 'OGG' then '0367'
				end,
				PolicyEligibilityGroupClass = '003'
		FROM DataIOTCSCoverage C
				INNER JOIN DataIOGeneric_200 D
					on	C.mapJobID = D.mapJobID
					and C.mapClientID = d.mapClientID
					and C.EmployeeID = d.Field2
					AND C.Product = '0045'
		where C.mapJobID = @intJobID
		and D.Field37 in ('300001', '240207', '240303', '240305', '240306', '240320', '240319','240321', 
		'240322', '240213', '240205', '240212', '240206', '240302', '240301')
/*------------------------------------------------------------------------------------------*/	
		UPDATE C	--All Others
			SET 	
				Division = 		
				case		
					when d.Field44 = 'HNL' then '0365'
					when d.Field44 = 'OGG' then '0368'
				end,
				PolicyEligibilityGroupClass = '003'
		FROM DataIOTCSCoverage C
				INNER JOIN DataIOGeneric_200 D
					on	C.mapJobID = D.mapJobID
					and C.mapClientID = d.mapClientID
					and C.EmployeeID = d.Field2
					AND C.Product = '0045'
		where C.mapJobID = @intJobID
		and D.Field37 not in ('210203', '210204', '210205', '210105', '210106', '210107',  '220202', 
		   '220205', '230204', '230416', '230417', '230418', '300001', '240207', '240303', '240305', 
		   '240306', '240320', '240319', '240321', '240322', '240213', '240205', '240212', '240206', 
		   '240302', '240301')
/*------------------------------------------------------------------------------------------*/	
		UPDATE C		-- HDQ (Product 0015)
			SET 
				Division = '0400',		
				PolicyEligibilityGroupClass = '004'
		FROM DataIOTCSCoverage C
				INNER JOIN DataIOGeneric_200 D
					on  C.mapJobID = D.mapJobID
					and C.mapClientID = d.mapClientID
					and C.EmployeeID = d.Field2
					and C.Product = '0045'
					AND D.Field44 = 'HDQ'
					AND D.Field37 not in ('210203', '210204', '210205', '210105', '210106', '210107', '220202', '220205') 
		where C.mapJobID = @intJobID
/*------------------------------------------------------------------------------------------*/	

		UPDATE C		-- UnMapped Divisions
			SET Division = '0500' 
		FROM DataIOTCSCoverage C
				INNER JOIN DataIOGeneric_200 D
					on  C.mapJobID = D.mapJobID
					and C.mapClientID = d.mapClientID
					and C.EmployeeID = d.Field2
					AND C.Product = '0045'
		where C.mapJobID = @intJobID
		AND C.Division IS NULL
		
		UPDATE C		-- Format Date (Product 0045)
			SET 
				EffectiveDateofEmployeeCoverage = 
					SUBSTRING(EffectiveDateofEmployeeCoverage,5,2) + '/' + SUBSTRING(EffectiveDateofEmployeeCoverage,7,2) + '/' + SUBSTRING(EffectiveDateofEmployeeCoverage,1,4)
		FROM DataIOTCSCoverage C
		where C.mapJobID = @intJobID
		and C.Product = '0045'

/*------------------------------------------------------------------------------------------*/	
/*------------------------------------------------------------------------------------------*/	

		UPDATE C	-- Update Choice and Post Tax if LTD option = 002 
			SET 	
				Choice = '02',	
				EmployeePostTaxContribution = '099990'
		FROM DataIOTCSCoverage C
				INNER JOIN DataIOGeneric_200 D
					on	C.mapJobID = D.mapJobID
					and C.mapClientID = d.mapClientID
					and C.EmployeeID = d.Field2
					AND C.Product = '0015'
					AND D.Field69 = '002'
		where C.mapJobID = @intJobID

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

/*------------------------------------------------------------------------------------------*/	
/*------------------------------------------------------------------------------------------*/	

/* Delete Coverage records for CoverageTerminationDate < 07/01/2015 minus 60 days 	*/
/* Only for FISTD (0031) and FILTD (0015) products      				*/

		DELETE C
		FROM DataIOTCSCoverage C
		where 	C.mapJobID = @intJobID
		AND Product IN ('0015', '0031')
		AND DATEDIFF(d, cast(CoverageTerminationDate as datetime), CAST('07/01/2015' as datetime)) > 60

	/******************************************************************
	Update Trailer Counts
	*******************************************************************/
	Set @varLogMsg = 'Update Trailer Counts'

	Update T
		Set T.TotalCoverageRecords = Right ('0000000000' + Convert (VarChar,(Select Count (*) 
			From DataIOTCSCoverage C Where C.mapJobID = @intJobID)),10)
	From DataIOTCSTrailer T
	Where	T.mapJobID = @intJobID

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	End Try
	
	Begin Catch
	
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	Select @varMessage =
	Case @intError
		When 10 Then 'Error at ' + @varLogMsg
		Else 'General Error at #' + Cast(@intError as varchar)
	End

	--This will Raise the Error with the SP Name :: Error Message Set Above
	Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	/*************************************************************************
	Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0
	RaisError (@varMessage, 16, 1)

	End Catch
	
End

go
dba.stagetodbo
go

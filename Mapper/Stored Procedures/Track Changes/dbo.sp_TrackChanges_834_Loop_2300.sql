CREATE PROCEDURE stage.sp_TrackChanges_834_Loop_2300
						(
						@intEmployersID		as int,
						@intJobsID 			as int,
						@intTestMode 		as int,
						@intFileLoadLogID	as int
						)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   	EmployersID,
		JobID
		
Returns :   	None

Authors	:	Christopher Richards		$Date

History:	Thuy Bui		04/06/2004	Modified
		SET		DTP03_Date_Time_Period = DATEADD(day, -1, PC.CoverageEndDate)
		s/b
		SET		DTP03_Date_Time_Period = DATEADD(day, -1, PC.CoverageBeginDate)


		Thuy Bui		05/04/2004	Modified
		Added code to map CoverageEndDate for dependent term record

		Nathan Johnson		06/22/2004	Modified
		Changed DTP*349 code to match DTP*348 if it is (1) less than DTP*349
		or (2) null for a term record.

		Nathan Johnson		07/09/2004	Modified
		Added code to change HD01 to '024' (Cancel/Term) if the DTP*349 date 
		is not null.

		Richard Collins		09/13/2004	Modified	
		Added code to update INS03 to 024 if all HD01 are set to 024 per TD#1559

		Richard Collins		09/23/2004	Modified
		Updated code on 9/13/04 to set INS04 = '07' when INS03 = '024' per TD #1703

		Nathan Johnson		10/11/2004	Modified
		Fixed bug in code added 6/22/04 per TD #1795.

		Nathan Johnson 		10/29/2003	Modified
		Changed the "update INS03 to 024 if all HD01 are set to 024" logic 
		to only apply to Change-Only files, unless there is an override in the 
		job registry.
		
		Nathan Johnson 		12/8/2003	Modified
		Fixed bug for DTP*349 logic where mapJobsID was hardcoded to '471'.

		Nathan Johnson		12/13/2003	Modified
		Fixed bug in logic to stamp DTP*349 for Dependents; was missing a join.

		Nathan Johnson		12/20/2004	Modified
		Extended logic added on 6/22/04 to use DTP303 instead of DTP348 if the job
		uses DTP303. 

		Richard W Collins	01/21/2005	Modified
		Changed where clause on HD01 = 024 logic to include change files having HD01 = 021
		or 001 added back and not being set to 024
		
		Richard W Collins 	02/22/2005 	Modified
		Added Cast to njohnson update on 6/22/2004...
		where set DTP*349 = DTP*348 if (DTP*349 < DTP*348) OR (DTP*349 is NULL)
		to cast date comparisons to datetime
		
		Jason Carden		06/15/2005	Modified
		Added logic to check for registry key "HD01Always030 = 1" in order to set ALL HD01
		values to 030.
		
		Richard W Collins	07/26/2005	Modified
		Added logic for New Registry Key ShowNewTermsOnAI which will show new terms 
		when the AdditionalInformation field = <Job Registry Value>
		
		Richard W Collins	10/27/2005	Modified
		TD #355 - Fixed issue where setting HD01 = '024' for termed products was not joined on
		ProductBAFFCode - This issue only occurs on files with multiple products.
		
		Richard W Collins	07/13/2006	Modified
		TD #1489 - Added AdditionalInformation to track changes to join on ProductBAFFCode
		since this can cause terms to not show on the file if an 834 file has 2 or more products
		AND the person is in a non-opt out option in one product and not the other.
		
		Gopala				02/01/2007	Modified
		TD #2099 - Added ProductBAFFCode to the DTP join since this was causing the incorrect
		DTP348/DTP349 updates.
		
		Gopala				04/10/2007	Modified
		TD #2017 - If Next Year Mode and coverage dropped for dependents and tracking
		changes against CY archive, use ProductPlanStartDate - 1 instead of 
		CoverageBeginDate
		
		Gopala				06/20/2007	Modified
		TD #2336 - Add additional WHERE selection for the DTP349 update to select Terms
		only.
	
		Gopala				12/03/2007	Modified
		TD #2017 - Further modified the logic to use camProducts instead of BAFF table.

		
Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@intSegmentID	int
DECLARE @varHideNewTermsOnAI  varchar(50)

--NM1 Segment (47) - Loop 2300 HD
SET	@intSegmentID = 47
EXEC sp_Change_Mark_New_Records_834_For_Segment	@intJobsID 		= @intJobsID, 
						@intSegmentID 		= @intSegmentID, 
						@vcAdditionalClause 	= ' AND ISNULL(A.[ProductBAFFCode],'''') = ISNULL(B.[ProductBAFFCode],'''') ',
						@intDetectChange	= 2,
						@intAddBackTerm 	= 2, 
						@intAddBackChange 	= 0
												
EXEC sp_TrackChanges_834_IncludeRequiredStatements	@intJobsID, 
							@intSourceSegmentID = @intSegmentID, 
							@intRequiredSegmentID = DEFAULT

--NM1 Segment (48) - Loop 2300 DTP
SET	@intSegmentID = 48
EXEC sp_Change_Mark_New_Records_834_For_Segment	@intJobsID 		= @intJobsID, 
						@intSegmentID 		= @intSegmentID, 
						@vcAdditionalClause 	= '  AND ISNULL(A.[ProductBAFFCode],'''') = ISNULL(B.[ProductBAFFCode],'''')  ',
						@intDetectChange	= 2,
						@intAddBackTerm 	= 2, 
						@intAddBackChange 	= 0,
						@intAddBackAll		= 1
												
EXEC sp_TrackChanges_834_IncludeRequiredStatements	@intJobsID, 
							@intSourceSegmentID = @intSegmentID, 
							@intRequiredSegmentID = DEFAULT

--NM1 Segment (49) - Loop 2300 AMT
SET	@intSegmentID = 49
EXEC sp_Change_Mark_New_Records_834_For_Segment	@intJobsID 		= @intJobsID, 
						@intSegmentID 		= @intSegmentID, 
						@vcAdditionalClause 	= '  AND ISNULL(A.[ProductBAFFCode],'''') = ISNULL(B.[ProductBAFFCode],'''') ',
						@intDetectChange	= 2,
						@intAddBackTerm 	= 2, 
						@intAddBackChange 	= 0
												
EXEC sp_TrackChanges_834_IncludeRequiredStatements	@intJobsID, 
							@intSourceSegmentID = @intSegmentID, 
							@intRequiredSegmentID = DEFAULT

--NM1 Segment (50) - Loop 2300 REF
SET	@intSegmentID = 50
EXEC sp_Change_Mark_New_Records_834_For_Segment	@intJobsID 		= @intJobsID, 
						@intSegmentID 		= @intSegmentID, 
						@vcAdditionalClause	= ' AND ISNULL(A.[ProductBAFFCode],'''') = ISNULL(B.[ProductBAFFCode],'''') ',
						@intDetectChange	= 2,
						@intAddBackTerm 	= 2, 
						@intAddBackChange 	= 0
												
EXEC sp_TrackChanges_834_IncludeRequiredStatements	@intJobsID, 
							@intSourceSegmentID = @intSegmentID, 
							@intRequiredSegmentID = DEFAULT

--NM1 Segment (51) - Loop 2300 IDC
SET	@intSegmentID = 51
EXEC sp_Change_Mark_New_Records_834_For_Segment	@intJobsID 		= @intJobsID, 
						@intSegmentID 		= @intSegmentID, 
						@vcAdditionalClause 	= ' AND ISNULL(A.[ProductBAFFCode],'''') = ISNULL(B.[ProductBAFFCode],'''') ',
						@intDetectChange	= 2,
						@intAddBackTerm 	= 2, 
						@intAddBackChange 	= 0
												
EXEC sp_TrackChanges_834_IncludeRequiredStatements	@intJobsID, 
							@intSourceSegmentID = @intSegmentID, 
							@intRequiredSegmentID = DEFAULT

/*******************
Error Whole Transactions 
	where ActionFlag = 'N'
	and 349 has an EndDate
*******************/

EXEC	sp_mapGetDBRegValue 	@intEmployersID, 
				@intJobsID, 
				'HideNewTermsOnAI',  	
				@varHideNewTermsOnAI OUTPUT
				
/*******************
Richard W Collins	07/26/2005	Modified
	Added logic for New Registry Key ShowNewTermsOnAI which will show new terms 
	when the AdditionalInformation field = <Job Registry Value>
*******************/

IF(ISNULL(@varHideNewTermsOnAI,'') = '')
BEGIN
				
	UPDATE	DO
	SET		IncludeInFile = 199
	FROM	DataOut834DTP DO
	WHERE	mapJobsID = @intJobsID
	AND		DTP01_Date_Time_Qualifier = '349'
	AND		DTP03_Date_Time_Period IS NOT NULL
	AND		ActionFlag = 'N'
END
ELSE
BEGIN
	UPDATE	DO
	SET		IncludeInFile = 199
	FROM	DataOut834DTP DO
	WHERE	mapJobsID = @intJobsID
	AND		DTP01_Date_Time_Qualifier = '349'
	AND		DTP03_Date_Time_Period IS NOT NULL
	AND		ActionFlag = 'N'
	AND		AdditionalInformation = @varHideNewTermsOnAI
END


UPDATE 	DOINS
SET		IncludeInFile = DODTP.IncludeInFile
FROM	DataOut834DTP DODTP
		INNER JOIN DataOut834INS DOINS
			ON DODTP.mapJobsID = DOINS.mapJobsID
			AND DODTP.MapperID = DOINS.MapperID
WHERE	DODTP.mapJobSID = @intJobsID
AND		DODTP.IncludeInFile = 199


--Error out all the records for this person in the INS Loop
EXEC sp_834_ChangeIncludeInFileFlag	@intEmployersID,
				@intJobsID,
				'DataOut834INS',
				199		--This will delete all records to 199 which match


/********************
Update the Term Date
********************/
--Update the 349 Date 1 day less than the CoverageBeginDate
UPDATE 	DODTP
SET		[DTP03_Date_Time_Period] = DATEADD(day, -1, PC.[CoverageBeginDate])
FROM	DataOut834DTP DODTP
		INNER JOIN DataOutSingleBAFFEmployeeCoverage PC
			ON 	DODTP.[mapJobsID] 		= 	PC.[mapJobsID]
			AND DODTP.[MapperID]	 		= 	PC.[MapperID]
			AND	DODTP.[ProductBAFFCode] 	= 	PC.[ProductsID]
WHERE	DODTP.[mapJobsID] = @intJobsID
AND		DODTP.[DTP03_Date_Time_Period] IS NULL
AND 	DODTP.[ActionFlag] LIKE 'T%'
AND 	DODTP.[DTP01_Date_Time_Qualifier] =	'349'


UPDATE 	DODTP
SET		[DTP03_Date_Time_Period] = ISNULL(DC.[CoverageEndDate], DATEADD(day, -1, DC.[CoverageBeginDate]))
FROM	DataOut834DTP DODTP
		INNER JOIN DataOutSingleBAFFDependents AS DE
			ON 	DE.[mapJobsID]		=	DODTP.[mapJobsID]
			AND DE.[MapperID]	 	= 	DODTP.[MapperID]
		INNER JOIN DataOutSingleBAFFEmployees AS P
			ON 	P.[mapJobsID] 		= 	DE.[mapJobsID]
			AND P.[PersonsID]	 	= 	DE.[PersonsID]
		INNER JOIN DataOutSingleBAFFEmployeeCoverage PC
			ON 	PC.[mapJobsID] 		= 	P.[mapJobsID]
			AND PC.[PersonsID]	 	= 	P.[PersonsID]
		INNER JOIN DataOutSingleBAFFDependentCoverage AS DC
			ON 	DC.[mapJobsID]		=	DE.[mapJobsID]
			AND DC.[DependentsID]		= 	DE.[DependentsID]
			AND	DC.[ProductsID]		=	PC.[ProductsID]
			AND	DODTP.[ProductBAFFCode] = 	PC.[ProductsID]
WHERE	DODTP.[mapJobsID] = @intJobsID
AND		DODTP.[DTP03_Date_Time_Period] IS NULL
AND 	DODTP.[ActionFlag] LIKE 'T%'
AND 	DODTP.[DTP01_Date_Time_Qualifier] =	'349'

/* ------------------------------------------------------------
njohnson 6/22/2004... we previously set DTP*349 to GETDATE() for either of these condition:
	1) if "Update the 349 Date 1 day less than the CoverageBeginDate" yielded no
	   results because the current coverage record could not be found in BAFF.
	2) if after the above rules had been enforced, DTP*349 was before DTP*348.
We actually do NOT want to do this, we want to set DTP*349 equal to DTP*348 if either of
these conditions are met.  

UPDATE 	DODTP
SET		[DTP03_Date_Time_Period] = GETDATE()
FROM	DataOut834DTP AS DODTP
WHERE	DODTP.[mapJobsID] = @intJobsID
AND		DODTP.[DTP03_Date_Time_Period] IS NULL
AND 	DODTP.[DTP01_Date_Time_Qualifier] = '349'
AND 	DODTP.[ActionFlag] LIKE 'T%'


--Update the 349 to GETDATE() when 349 <= 348 (both segment 48)
UPDATE 	DODTP
SET		[DTP03_Date_Time_Period] = GETDATE()
FROM	DataOut834DTP AS DODTP
		INNER JOIN DataOut834DTP DODTP1
			ON 	DODTP.[mapJobsID] = DODTP1.[mapJobsID]
			AND DODTP.[MapperID] = DODTP1.[MapperID]
			AND	DODTP.[ProductBAFFCode] = DODTP1.[ProductBAFFCode]
			AND DODTP.[DTP01_Date_Time_Qualifier] = '349'
			AND DODTP1.[DTP01_Date_Time_Qualifier] = '348'
WHERE	DODTP.[mapJobsID] = @intJobsID
AND		CAST(DODTP.[DTP03_Date_Time_Period] as datetime) < CAST(DODTP1.[DTP03_Date_Time_Period] as datetime)
AND 	DODTP.[ActionFlag] LIKE 'T%'
*/


-- njohnson 6/22/2004...
-- set DTP*349 = DTP*348 if (DTP*349 < DTP*348) OR (DTP*349 is NULL)
UPDATE 	DTP349
SET	[DTP03_Date_Time_Period] = DTP348.[DTP03_Date_Time_Period]
FROM	DataOut834DTP DTP349
JOIN 	DataOut834DTP DTP348 
	ON DTP348.mapJobsID = DTP349.mapJobsID 
	AND DTP348.MapperID = DTP349.MapperID 
--TD #	2099
	AND	ISNULL(DTP348.[ProductBAFFCode],'') 	= 	ISNULL(DTP349.[ProductBAFFCode],'')
--
WHERE	DTP348.[mapJobsID] = @intJobsID
AND	((DTP349.[DTP03_Date_Time_Period] IS NULL)
	OR
	(Cast(DTP349.[DTP03_Date_Time_Period] as datetime) < cast(DTP348.[DTP03_Date_Time_Period] as datetime)) )
AND 	DTP348.[DTP01_Date_Time_Qualifier] = '348'
AND 	DTP349.[DTP01_Date_Time_Qualifier] = '349'
AND	DTP349.IncludeInFile = 1
AND 	DTP348.[ActionFlag] LIKE 'T%'
--#2336
AND 	DTP349.[ActionFlag] LIKE 'T%'

-- njohnson 12/20/2004...
-- same as above, but use DTP*303 instead of DTP*348
UPDATE 	DTP349
SET	[DTP03_Date_Time_Period] = DTP303.[DTP03_Date_Time_Period]
FROM	DataOut834DTP DTP349
JOIN 	DataOut834DTP DTP303 
	ON DTP303.mapJobsID = DTP349.mapJobsID 
	AND DTP303.MapperID = DTP349.MapperID 
--TD #	2099
	AND	ISNULL(DTP303.[ProductBAFFCode],'') 	= 	ISNULL(DTP349.[ProductBAFFCode],'')
--
WHERE	DTP303.[mapJobsID] = @intJobsID
AND	((DTP349.[DTP03_Date_Time_Period] IS NULL)
	OR
	(Cast(DTP349.[DTP03_Date_Time_Period] as datetime) < cast(DTP303.[DTP03_Date_Time_Period] as datetime )) )
AND 	DTP303.[DTP01_Date_Time_Qualifier] = '303'
AND 	DTP349.[DTP01_Date_Time_Qualifier] = '349'
AND	DTP349.IncludeInFile = 1
AND 	DTP303.[ActionFlag] LIKE 'T%'
--#2336
AND 	DTP349.[ActionFlag] LIKE 'T%'



/*************************************************************************
TD #2017 - If Next Year Mode and coverage dropped for dependents and tracking
changes against CY archive, use ProductPlanStartDate - 1 instead of 
CoverageBeginDate
*************************************************************************/
DECLARE @intNextYearMode		int
SELECT 	@intNextYearMode = NextYearMode
FROM 	mapJobsPrefs
WHERE 	mapJobsID = @intJobsID

IF(ISNULL(@intNextYearMode,'') = '1')
BEGIN
-- If NY mode and coverage termed, 
	UPDATE 	DTP349
	SET	[DTP03_Date_Time_Period] = DATEADD(day, -1, PROD.[ProductPlanStartDate])
	FROM	DataOut834DTP DTP349
	INNER JOIN ArchiveDataOut834DTP ADTP349
		ON DTP349.mapJobsID = ADTP349.mapJobsID 
		AND DTP349.MapperID = ADTP349.MapperID 
		AND DTP349.DTP01_Date_Time_Qualifier = ADTP349.DTP01_Date_Time_Qualifier
		AND DTP349.ProductBAFFCode = ADTP349.ProductBAFFCode
	INNER JOIN mapJobsLog JL -- use the mapjoblog to determine status of prior run
		ON ADTP349.mapJobsID = JL.mapJobsID
		AND ADTP349.mapFileLoadLogID = JL.mapFileLoadLogID
		AND JL.mapFunctionsID = 36 -- Pick one record Ex. Data Processor
		AND isnull(JL.NextYearMode,'0') = 0
	INNER JOIN camProducts AS PROD
		ON 	PROD.[EmployersID]	=	DTP349.[mapEmployersID]
		AND	PROD.[EmployerKey] 	= 	DTP349.[ProductBAFFCode]
	WHERE	DTP349.[mapJobsID] = @intJobsID
	AND	DTP349.DTP01_Date_Time_Qualifier = '349'
	AND	(DTP349.[DTP03_Date_Time_Period] IS NOT NULL)
	AND	DTP349.IncludeInFile = 1
	AND	DTP349.IsSubscriber  = 0
	AND 	DTP349.[ActionFlag] LIKE 'T%'
END
/***************************************************************************/




-- jcarden 6/15/2005
-- Check for registry key "HD01Always030 = 1" to NOT populate HD01 code to '024'
DECLARE @intHD01Override INT

EXEC	sp_mapGetDBRegValue 	@intEmployersID, 
				@intJobsID, 
				'HD01Always030',  	
				@intHD01Override OUTPUT

IF (isnull(@intHD01Override, 0) = 1)
	BEGIN
		UPDATE 	HD
		SET	HD01_Maintenance_Type_Code = '030'
		FROM	DataOut834HD HD
		WHERE 	HD.mapJobsID = @intJobsID
	END
ELSE
	BEGIN
		-- njohnson 7/9/2004...
		-- Change HD01 code to '024' (Cancel/Term) if the DTP*349 date is not null
		UPDATE 	HD
		SET	HD01_Maintenance_Type_Code = '024'
		FROM	DataOut834HD HD
		JOIN	DataOut834DTP DTP ON HD.mapJobsID = DTP.mapJobsID
					AND HD.MapperID = DTP.MapperID
					AND dbo.ParentDMTableID(DTP.mapDMTableID, DEFAULT) = HD.mapDMTableID
					AND	HD.ProductBAFFCode = DTP.ProductBAFFCode
		WHERE 	HD.mapJobsID = @intJobsID
		AND	DTP01_Date_Time_Qualifier = '349'
		AND	DTP03_Date_Time_Period IS NOT NULL
		-- Removed per RWC / NJohnson - 1/21/05
		-- Change files, having HD01 = 001 or 021 added back from archives were not getting set to
		-- 024
		--AND	HD01_Maintenance_Type_Code = '030'
	END

--  njohnson 10/29/2004
--  If all HD loops are termed, set INS03=024 and INS04=07,
--  but only if this is a change-only file OR there is an 
--  override key that says to do it anyway.
DECLARE @intAuditMode INT,
	@intINS03Override INT

SELECT @intAuditMode = AuditMode FROM mapJobsPrefs WHERE mapJobsID = @intJobsID
EXEC	sp_mapGetDBRegValue 	@intEmployersID, 
				@intJobsID, 
				'UpdateINS03To024ForTerms',  	
				@intINS03Override OUTPUT


if (isnull(@intINS03Override, 0) = 1) or (isnull(@intAuditMode, 0) = 0)
	UPDATE 	DataOut834INS
	SET	INS03_Maintenance_Type_Code = '024',
		INS04_Maintain_Reason_Code = '07'
	FROM	DataOut834INS 
	WHERE	mapJobsID = @intJobsID
	AND	mapFileLoadLogID = @intFileLoadLogID
	AND	
	(	
		MapperID Not In
		(
			SELECT	MapperID 
			FROM  	DataOut834HD 
			WHERE 	HD01_Maintenance_Type_Code in 
				('030','001','002','021','025','026','032')
			AND	mapJobsID = @intJobsID
			AND	mapFileLoadLogID = @intFileLoadLogID
		)
	AND	MapperID In
		(
			SELECT	MapperID 
			FROM  	DataOut834HD 
			WHERE 	HD01_Maintenance_Type_Code = '024'
			AND	mapJobsID = @intJobsID
			AND	mapFileLoadLogID = @intFileLoadLogID
		)
	)


/***Make sure the DTP Items in the 2000 Loop are correct****/
UPDATE	DO
SET		IncludeInFile = 99
FROM	DataOut834DTP DO
WHERE	mapJobsID = @intJobsID
AND		mapSegmentID = 48
--AND		DTP01_Date_Time_Qualifier IN ('337','357')
AND		DTP03_Date_Time_Period IS NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go

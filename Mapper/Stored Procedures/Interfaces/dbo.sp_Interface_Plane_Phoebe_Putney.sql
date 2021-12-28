   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_Interface_Plane_Phoebe_Putney]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_Interface_Plane_Phoebe_Putney]
GO

CREATE PROCEDURE [dbo].[sp_Interface_Plane_Phoebe_Putney]
	(
		@intEmployersID as int, 
		@intJobsID 		as int
	)

AS


/******************************************************************
Purpose :	This Proc will do a 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui		05/31/2006	Created

History:	
			

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET 	@intEmployersID	= 10002
SET		@intJobsID 		= 908

exec 	dbo.sp_Interface_Plane_Phoebe_Putney 	@intEmployersID, 
												@intJobsID
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @intTestMode			int
DECLARE @intNextYearMode		int
DECLARE @intTrackChanges		int
DECLARE @varLSPrefix			varchar(500)
DECLARE @intLogLoadID			int
DECLARE @intCampusEmployersID	int

DECLARE @varLogMsg				varchar(200)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	
	SET 	@intEmployersID 	= 10002
	SET 	@intJobsID 			= 908
*/


SET NOCOUNT ON


/*************************************************************************
TEST MODE - Next Year Mode
See if we are supposed to be running in Test Mode -
	TestMode = 1 		- Do not update Campus in Test Mode
	NextYearMode = 1 	- Pull from Next Year Tables
	TrackChanges = 1 	- Perform Change Detection
*************************************************************************/
--Set the Defaults for these Vars
exec sp_get_Job_Prefs	@intEmployersID, 
						@intJobsID,
						@intTestMode 		OUTPUT,
						@intNextYearMode	OUTPUT,
						@intTrackChanges	OUTPUT

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
LOG LOAD ID
Get the Next LogLoad ID
*************************************************************************/
--Get the Next LogLoad ID
EXEC @intLogLoadID = sp_LogLoad_NoSelect	@intEmployersID, 
											@intJobsID, 
											NULL, 
											NULL, 
											NULL, 
											NULL
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 2
		GOTO 	ERRORHANDLER
	END




/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
EXEC sp_dt_BAFFIN_DATAOUTSINGLE		@intEmployersID, 
									@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 6
		GOTO 	ERRORHANDLER
	END


--Call the Dynamic Mapper sp
EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 7
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 8
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
		ADDITIONAL CONVERSION
*************************************************************************/
UPDATE	DO
SET		[ProductBAFFCode1]			=	EC.[ProductsID],
		[OptionBAFFCode1]			=	EC.[OptionsID],
		[CoverageLevelBAFFCode1]	=	EC.[CoverageLevelsID]
FROM	DataOutPlanePhoebePutney AS DO
		INNER JOIN DataOutSingleBAFFEmployees AS EM			ON 	EM.[mapJobsID] 	= 	DO.[mapJobsID]
															AND EM.[MapperID] 	= 	DO.[PersonsMapperID]
															AND	EM.[OrgField2] 	= 	'C'
		INNER JOIN DataOutSingleBAFFEmployeeCoverage AS EC	ON 	EC.[mapJobsID] 	= 	DO.[mapJobsID]
															AND EC.[MapperID] 	= 	DO.[PersonsMapperID]
															AND	EC.[ProductsID]	=	'1'
															AND	EC.[OptionsID] 	!= 	'99'
WHERE	DO.[mapJobsID] = @intJobsID


UPDATE	DO
SET		[ProductBAFFCode2]			=	EC.[ProductsID],
		[OptionBAFFCode2]			=	EC.[OptionsID],
		[CoverageLevelBAFFCode2]	=	EC.[CoverageLevelsID]
FROM	DataOutPlanePhoebePutney AS DO
		INNER JOIN DataOutSingleBAFFEmployees AS EM			ON 	EM.[mapJobsID] 	= 	DO.[mapJobsID]
															AND EM.[MapperID] 	= 	DO.[PersonsMapperID]
															AND	EM.[OrgField2] 	= 	'C'
		INNER JOIN DataOutSingleBAFFEmployeeCoverage AS EC	ON 	EC.[mapJobsID] 	= 	DO.[mapJobsID]
															AND EC.[MapperID] 	= 	DO.[PersonsMapperID]
															AND	EC.[ProductsID]	=	'2'
															AND	EC.[OptionsID] 	!= 	'99'
WHERE	DO.[mapJobsID] = @intJobsID


UPDATE	DO
SET		[ProductBAFFCode3]			=	EC.[ProductsID],
		[OptionBAFFCode3]			=	EC.[OptionsID],
		[CoverageLevelBAFFCode3]	=	EC.[CoverageLevelsID]
FROM	DataOutPlanePhoebePutney AS DO
		INNER JOIN DataOutSingleBAFFEmployees AS EM			ON 	EM.[mapJobsID] 	= 	DO.[mapJobsID]
															AND EM.[MapperID] 	= 	DO.[PersonsMapperID]
															AND	EM.[OrgField2] 	= 	'C'
		INNER JOIN DataOutSingleBAFFEmployeeCoverage AS EC	ON 	EC.[mapJobsID] 	= 	DO.[mapJobsID]
															AND EC.[MapperID] 	= 	DO.[PersonsMapperID]
															AND	EC.[ProductsID]	=	'3'
															AND	EC.[OptionsID] 	!= 	'99'
WHERE	DO.[mapJobsID] = @intJobsID


SET @varLogMsg = 'BAFFCode Information'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 99
		GOTO 	ERRORHANDLER
	END
	

	

DECLARE @intPersonsCount as int
DECLARE @intPersonsTotal as int
DECLARE @intDepenendentsCount as int
DECLARE @intDepenendentsTotal as int
DECLARE @intPersonsID as int
DECLARE @intDependentsID as int
DECLARE @intMaxSuffixID as int


SET @intPersonsCount = 0
SET @intPersonsTotal = 0





CREATE TABLE #Per
(
	RecordID  int Identity(1,1) NOT NULL,
	PersonsID  int NULL
		
)




INSERT INTO #Per (PersonsID)
SELECT Distinct PersonsID
FROM 	DataOutPlanePhoebePutney DO
WHERE	DO.[mapJobsID] = @intJobsID
AND DO.[RelationshiptoSubscriber] = 'D'

SELECT 	@intPersonsTotal = COUNT(*)
FROM	#Per

WHILE (@intPersonsCount < @intPersonsTotal)
BEGIN

	CREATE TABLE #Dep
	(
		RecordID  int Identity(1,1)  NOT NULL,
		PersonsID  int NULL,
		DependentsID  varchar(100) NULL
			
	)
	
	SET	@intPersonsCount = @intPersonsCount + 1
	
	SELECT @intPersonsID = PersonsID
	FROM	#Per
	WHERE	RecordID = @intPersonsCount
	
	DELETE FROM #Dep
		
	INSERT INTO #Dep (PersonsID, DependentsID)
	SELECT @intPersonsID, DO.DependentsMapperID
	FROM 	DataOutPlanePhoebePutney DO
			INNER JOIN DataOutSingleBAFFDependents BAFFDE
				ON 	BAFFDE.[mapJobsID] = DO.[mapJobsID]
				AND	BAFFDE.[PersonsID] = DO.[PersonsID]
				AND	BAFFDE.[DependentsMapperID] = DO.[DependentsMapperID]
	WHERE	DO.[mapJobsID] = @intJobsID
	AND 	DO.[RelationshiptoSubscriber] = 'D'
	AND 	DO.[PersonsID] = @intPersonsID
	AND		BAFFDE.[DependentsID] >= 1000000000 
	
	
	SELECT @intMaxSuffixID = ISNULL(max(cast(BAFFDE.[DependentsID] as int)),2)
	FROM 	DataOutPlanePhoebePutney DO
			INNER JOIN DataOutSingleBAFFDependents BAFFDE
				ON 	BAFFDE.[mapJobsID] = DO.[mapJobsID]
				AND	BAFFDE.[PersonsID] = DO.[PersonsID]
				AND	BAFFDE.[DependentsMapperID] = DO.[DependentsMapperID]
	WHERE	DO.[mapJobsID] = @intJobsID
	AND 	DO.[RelationshiptoSubscriber] = 'D'
	AND 	DO.[PersonsID] = @intPersonsID
	AND		Cast(BAFFDE.[DependentsID] as int) < 1000000000
	
	
	UPDATE	DO
	SET 	[Suffix] = LEFT(Cast((d.[RecordID] + @intMaxSuffixID) as varchar),2)
	FROM	DataOutPlanePhoebePutney DO
			INNER JOIN #Dep d
				ON	d.[PersonsID] = DO.[PersonsID]
				AND d.[DependentsID] = DO.[DependentsMapperID]
	WHERE	DO.[mapJobsID] = @intJobsID
	AND		d.[PersonsID] = @intPersonsID

	
	DROP TABLE #Dep

END

DROP TABLE #Per

/*
UPDATE	DO
SET		[Suffix]	=	'3'
FROM	DataOutPlanePhoebePutney AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[IsSubscriber] = 0
AND		[Suffix] != 2
*/


	
-- RWC update
UPDATE	DO
SET		[Suffix]	=	'01'
FROM	DataOutPlanePhoebePutney AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[IsSubscriber] = 1


-- RWC update
UPDATE	DO
SET		[Suffix]	=	'02'
FROM	DataOutPlanePhoebePutney DO
WHERE	DO.[mapJobsID] = @intJobsID
AND 	DO.[RelationshiptoSubscriber] = 'S'




SET @varLogMsg = 'Suffix Conversion'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 99
		GOTO 	ERRORHANDLER
	END


UPDATE	DO
SET		[CampuseeCoverageLevelsID]	=	
			CASE
				WHEN CAST(ISNULL(CoverageLevelBAFFCode1, 0) AS int) > CAST(ISNULL(CoverageLevelBAFFCode2, 0) AS int) THEN CAST(CoverageLevelBAFFCode1 AS int)
				ELSE CAST(ISNULL(CoverageLevelBAFFCode2, 0) AS int)
			END,
		[CampuseeCoverageLevelsIDNonFlip] = 
			CASE
				WHEN CAST(ISNULL(CoverageLevelBAFFCode1, 0) AS int) > CAST(ISNULL(CoverageLevelBAFFCode2, 0) AS int) THEN CAST(CoverageLevelBAFFCode1 AS int)
				ELSE CAST(ISNULL(CoverageLevelBAFFCode2, 0) AS int)
			END
FROM	DataOutPlanePhoebePutney AS DO
WHERE	[mapJobsID] = @intJobsID


UPDATE	DO
SET		[CampuseeCoverageLevelsID]	=	
			CASE
				WHEN CampuseeCoverageLevelsID > CAST(ISNULL(CoverageLevelBAFFCode3, 0) AS int) THEN CampuseeCoverageLevelsID
				ELSE CAST(ISNULL(CoverageLevelBAFFCode3, 0) AS int)
			END,
		[CampuseeCoverageLevelsIDNonFlip]	=	
			CASE
				WHEN CampuseeCoverageLevelsID > CAST(ISNULL(CoverageLevelBAFFCode3, 0) AS int) THEN CampuseeCoverageLevelsID
				ELSE CAST(ISNULL(CoverageLevelBAFFCode3, 0) AS int)
			END	
FROM	DataOutPlanePhoebePutney AS DO
WHERE	[mapJobsID] = @intJobsID


UPDATE	DO
SET		[CampuseeCoverageLevelsID]	=	
			CASE
				WHEN CampuseeCoverageLevelsID = 3 THEN 4
				WHEN CampuseeCoverageLevelsID = 4 THEN 3
				ELSE CampuseeCoverageLevelsID 
			END,
		[CampuseeCoverageLevelsIDNonFlip]	=	
			CASE
				WHEN CampuseeCoverageLevelsID = 3 THEN 3
				WHEN CampuseeCoverageLevelsID = 4 THEN 4
				ELSE CampuseeCoverageLevelsID 
			END	
FROM	DataOutPlanePhoebePutney AS DO
WHERE	[mapJobsID] = @intJobsID


SET @varLogMsg = 'CampuseeCoverageLevelsID Conversion'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 99
		GOTO 	ERRORHANDLER
	END


UPDATE	DO
SET		[EmployerGroupNumber]	=	
			CASE
				WHEN EM.[LocationName] != 'PW' AND
						(	
							DO.[OptionBAFFCode1] IS NULL OR
							ISNULL(DO.[OptionBAFFCode1], '') = '1'
							) AND
						(
							ISNULL(DO.[ProductBAFFCode1], '') = '1' AND
							ISNULL(DO.[ProductBAFFCode2], '') = '2' AND
							ISNULL(DO.[ProductBAFFCode3], '') = '3'
							) THEN 'PPM*' + CAST(DO.[CampuseeCoverageLevelsID] AS varchar) + '1' + 'A'
				WHEN EM.[LocationName] != 'PW' AND
						(	
							DO.[OptionBAFFCode1] IS NULL OR
							ISNULL(DO.[OptionBAFFCode1], '') = '1'
							) AND
						(
							ISNULL(DO.[ProductBAFFCode1], '') = '1' AND
							ISNULL(DO.[ProductBAFFCode2], '') = '2' AND
							ISNULL(DO.[ProductBAFFCode3], '') = ''
							) THEN 'PPM*' + CAST(DO.[CampuseeCoverageLevelsID] AS varchar) + '2' + 'A'
				WHEN EM.[LocationName] != 'PW' AND
						(	
							DO.[OptionBAFFCode1] IS NULL OR
							ISNULL(DO.[OptionBAFFCode1], '') = '1'
							) AND
						(
							ISNULL(DO.[ProductBAFFCode1], '') = '1' AND
							ISNULL(DO.[ProductBAFFCode2], '') = '' 	AND
							ISNULL(DO.[ProductBAFFCode3], '') = '3'
							) THEN 'PPM*' + CAST(DO.[CampuseeCoverageLevelsID] AS varchar) + '3' + 'A'
				WHEN EM.[LocationName] != 'PW' AND
						(	
							DO.[OptionBAFFCode1] IS NULL OR
							ISNULL(DO.[OptionBAFFCode1], '') = '1'
							) AND
						(
							ISNULL(DO.[ProductBAFFCode1], '') = '1' AND
							ISNULL(DO.[ProductBAFFCode2], '') = '' 	AND
							ISNULL(DO.[ProductBAFFCode3], '') = ''
							) THEN 'PPM*' + CAST(DO.[CampuseeCoverageLevelsID] AS varchar) + '4' + 'A'
				WHEN EM.[LocationName] != 'PW' AND
						(	
							DO.[OptionBAFFCode1] IS NULL OR
							ISNULL(DO.[OptionBAFFCode1], '') = '1'
							) AND
						(
							ISNULL(DO.[ProductBAFFCode1], '') = '' 	AND
							ISNULL(DO.[ProductBAFFCode2], '') = '2' AND
							ISNULL(DO.[ProductBAFFCode3], '') = '3'
							) THEN 'PPM*' + CAST(DO.[CampuseeCoverageLevelsID] AS varchar) + '5' + 'A'
				WHEN EM.[LocationName] != 'PW' AND
						(	
							DO.[OptionBAFFCode1] IS NULL OR
							ISNULL(DO.[OptionBAFFCode1], '') = '1'
							) AND
						(
							ISNULL(DO.[ProductBAFFCode1], '') = '' 	AND
							ISNULL(DO.[ProductBAFFCode2], '') = '2' AND
							ISNULL(DO.[ProductBAFFCode3], '') = ''
							) THEN 'PPM*' + CAST(DO.[CampuseeCoverageLevelsID] AS varchar) + '6' + 'A'
				WHEN EM.[LocationName] != 'PW' AND
						(	
							DO.[OptionBAFFCode1] IS NULL OR
							ISNULL(DO.[OptionBAFFCode1], '') = '1'
							) AND
						(
							ISNULL(DO.[ProductBAFFCode1], '') = '' 	AND
							ISNULL(DO.[ProductBAFFCode2], '') = '' 	AND
							ISNULL(DO.[ProductBAFFCode3], '') = '3'
							) THEN 'PPM*' + CAST(DO.[CampuseeCoverageLevelsID] AS varchar) + '7' + 'A'
				ELSE DO.[EmployerGroupNumber]
			END
FROM	DataOutPlanePhoebePutney AS DO
		INNER JOIN DataOutSingleBAFFEmployees AS EM	ON	EM.[mapJobsID]	=	DO.[mapJobsID]
													AND	EM.[MapperID]	=	DO.[PersonsMapperID]
WHERE	DO.[mapJobsID] = @intJobsID


SET @varLogMsg = 'EmployerGroupNumber Conversion 1'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 99
		GOTO 	ERRORHANDLER
	END


UPDATE	DO
SET		[EmployerGroupNumber]	=	
			CASE
				WHEN EM.[LocationName] = 'PW' AND
						(	
							DO.[OptionBAFFCode1] IS NULL OR
							ISNULL(DO.[OptionBAFFCode1], '') = '1'
							) AND
						(
							ISNULL(DO.[ProductBAFFCode1], '') = '' 	AND
							ISNULL(DO.[ProductBAFFCode2], '') = '2' AND
							ISNULL(DO.[ProductBAFFCode3], '') = '3'
							) THEN 'PWH*' + CAST(DO.[CampuseeCoverageLevelsIDNonFlip] AS varchar) + '1' + 'A'
				WHEN EM.[LocationName] = 'PW' AND
						(	
							DO.[OptionBAFFCode1] IS NULL OR
							ISNULL(DO.[OptionBAFFCode1], '') = '1'
							) AND
						(
							ISNULL(DO.[ProductBAFFCode1], '') = '' 	AND
							ISNULL(DO.[ProductBAFFCode2], '') = '2' AND
							ISNULL(DO.[ProductBAFFCode3], '') = ''
							) THEN 'PWH*' + CAST(DO.[CampuseeCoverageLevelsIDNonFlip] AS varchar) + '2' + 'A'
				WHEN EM.[LocationName] = 'PW' AND
						(	
							DO.[OptionBAFFCode1] IS NULL OR
							ISNULL(DO.[OptionBAFFCode1], '') = '1'
							) AND
						(
							ISNULL(DO.[ProductBAFFCode1], '') = '' 	AND
							ISNULL(DO.[ProductBAFFCode2], '') = '' 	AND
							ISNULL(DO.[ProductBAFFCode3], '') = '3'
							) THEN 'PWH*' + CAST(DO.[CampuseeCoverageLevelsIDNonFlip] AS varchar) + '3' + 'A'
				WHEN EM.[LocationName] = 'PW' AND
						(	
							DO.[OptionBAFFCode1] IS NULL OR
							ISNULL(DO.[OptionBAFFCode1], '') = '1'
							) AND
						(
							ISNULL(DO.[ProductBAFFCode1], '') = '1' AND
							ISNULL(DO.[ProductBAFFCode2], '') = '2' AND
							ISNULL(DO.[ProductBAFFCode3], '') = '3'
							) THEN 'PWH*' + CAST(DO.[CampuseeCoverageLevelsIDNonFlip] AS varchar) + '8' + 'A'
				WHEN EM.[LocationName] = 'PW' AND
						(	
							DO.[OptionBAFFCode1] IS NULL OR
							ISNULL(DO.[OptionBAFFCode1], '') = '1'
							) AND
						(
							ISNULL(DO.[ProductBAFFCode1], '') = '1' AND
							ISNULL(DO.[ProductBAFFCode2], '') = '2' AND
							ISNULL(DO.[ProductBAFFCode3], '') = ''
							) THEN 'PWH*' + CAST(DO.[CampuseeCoverageLevelsIDNonFlip] AS varchar) + '9' + 'A'
				WHEN EM.[LocationName] = 'PW' AND
						(	
							DO.[OptionBAFFCode1] IS NULL OR
							ISNULL(DO.[OptionBAFFCode1], '') = '1'
							) AND
						(
							ISNULL(DO.[ProductBAFFCode1], '') = '1' AND
							ISNULL(DO.[ProductBAFFCode2], '') = '' 	AND
							ISNULL(DO.[ProductBAFFCode3], '') = '3'
							) THEN 'PWH*' + CAST(DO.[CampuseeCoverageLevelsIDNonFlip] AS varchar) + 'A' + 'A'
				WHEN EM.[LocationName] = 'PW' AND
						(	
							DO.[OptionBAFFCode1] IS NULL OR
							ISNULL(DO.[OptionBAFFCode1], '') = '1'
							) AND
						(
							ISNULL(DO.[ProductBAFFCode1], '') = '1' AND
							ISNULL(DO.[ProductBAFFCode2], '') = '' 	AND
							ISNULL(DO.[ProductBAFFCode3], '') = ''
							) THEN 'PWH*' + CAST(DO.[CampuseeCoverageLevelsIDNonFlip] AS varchar) + 'B' + 'A'
				ELSE DO.[EmployerGroupNumber]
			END
FROM	DataOutPlanePhoebePutney AS DO
		INNER JOIN DataOutSingleBAFFEmployees AS EM	ON	EM.[mapJobsID]	=	DO.[mapJobsID]
													AND	EM.[MapperID]	=	DO.[PersonsMapperID]
WHERE	DO.[mapJobsID] = @intJobsID


SET @varLogMsg = 'EmployerGroupNumber Conversion 2'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 99
		GOTO 	ERRORHANDLER
	END


UPDATE	DO
SET		[EmployerGroupNumber]	=	
			CASE
				WHEN EM.[LocationName] != 'PW' AND
						(	ISNULL(DO.[OptionBAFFCode1], '') = '2'	) AND
						(
							ISNULL(DO.[ProductBAFFCode1], '') = '1' AND
							ISNULL(DO.[ProductBAFFCode2], '') = '2' AND
							ISNULL(DO.[ProductBAFFCode3], '') = '3'
							) THEN 'PHD*' + CAST(DO.[CampuseeCoverageLevelsID] AS varchar) + '1' + 'A'
				WHEN EM.[LocationName] != 'PW' AND
						(	ISNULL(DO.[OptionBAFFCode1], '') = '2'	) AND
						(
							ISNULL(DO.[ProductBAFFCode1], '') = '1' AND
							ISNULL(DO.[ProductBAFFCode2], '') = '2' AND
							ISNULL(DO.[ProductBAFFCode3], '') = ''
							) THEN 'PHD*' + CAST(DO.[CampuseeCoverageLevelsID] AS varchar) + '2' + 'A'
				WHEN EM.[LocationName] != 'PW' AND
						(	ISNULL(DO.[OptionBAFFCode1], '') = '2'	) AND
						(
							ISNULL(DO.[ProductBAFFCode1], '') = '1' AND
							ISNULL(DO.[ProductBAFFCode2], '') = '' 	AND
							ISNULL(DO.[ProductBAFFCode3], '') = '3'
							) THEN 'PHD*' + CAST(DO.[CampuseeCoverageLevelsID] AS varchar) + '3' + 'A'
				WHEN EM.[LocationName] != 'PW' AND
						(	ISNULL(DO.[OptionBAFFCode1], '') = '2'	) AND
						(
							ISNULL(DO.[ProductBAFFCode1], '') = '1' AND
							ISNULL(DO.[ProductBAFFCode2], '') = '' 	AND
							ISNULL(DO.[ProductBAFFCode3], '') = ''
							) THEN 'PHD*' + CAST(DO.[CampuseeCoverageLevelsID] AS varchar) + '4' + 'A'
				WHEN EM.[LocationName] != 'PW' AND
						(	ISNULL(DO.[OptionBAFFCode1], '') = '2'	) AND
						(
							ISNULL(DO.[ProductBAFFCode1], '') = '' 	AND
							ISNULL(DO.[ProductBAFFCode2], '') = '2' AND
							ISNULL(DO.[ProductBAFFCode3], '') = '3'
							) THEN 'PHD*' + CAST(DO.[CampuseeCoverageLevelsID] AS varchar) + '5' + 'A'
				WHEN EM.[LocationName] != 'PW' AND
						(	ISNULL(DO.[OptionBAFFCode1], '') = '2'	) AND
						(
							ISNULL(DO.[ProductBAFFCode1], '') = '' 	AND
							ISNULL(DO.[ProductBAFFCode2], '') = '2' AND
							ISNULL(DO.[ProductBAFFCode3], '') = ''
							) THEN 'PHD*' + CAST(DO.[CampuseeCoverageLevelsID] AS varchar) + '6' + 'A'
				WHEN EM.[LocationName] != 'PW' AND
						(	ISNULL(DO.[OptionBAFFCode1], '') = '2'	) AND
						(
							ISNULL(DO.[ProductBAFFCode1], '') = '' 	AND
							ISNULL(DO.[ProductBAFFCode2], '') = '' 	AND
							ISNULL(DO.[ProductBAFFCode3], '') = '3'
							) THEN 'PHD*' + CAST(DO.[CampuseeCoverageLevelsID] AS varchar) + '7' + 'A'
				ELSE DO.[EmployerGroupNumber]
			END
FROM	DataOutPlanePhoebePutney AS DO
		INNER JOIN DataOutSingleBAFFEmployees AS EM	ON	EM.[mapJobsID]	=	DO.[mapJobsID]
													AND	EM.[MapperID]	=	DO.[PersonsMapperID]
WHERE	DO.[mapJobsID] = @intJobsID


SET @varLogMsg = 'EmployerGroupNumber Conversion 3'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 99
		GOTO 	ERRORHANDLER
	END


UPDATE	DO
SET		[EmployerGroupNumber]	=	
			CASE
				WHEN EM.[LocationName] = 'PW' AND
						(	ISNULL(DO.[OptionBAFFCode1], '') = '2'	) AND
						(
							ISNULL(DO.[ProductBAFFCode1], '') = '1' AND
							ISNULL(DO.[ProductBAFFCode2], '') = '2' AND
							ISNULL(DO.[ProductBAFFCode3], '') = '3'
							) THEN 'PWD*' + CAST(DO.[CampuseeCoverageLevelsID] AS varchar) + '1' + 'A'
				WHEN EM.[LocationName] = 'PW' AND
						(	ISNULL(DO.[OptionBAFFCode1], '') = '2'	) AND
						(
							ISNULL(DO.[ProductBAFFCode1], '') = '1' AND
							ISNULL(DO.[ProductBAFFCode2], '') = '2' AND
							ISNULL(DO.[ProductBAFFCode3], '') = ''
							) THEN 'PWD*' + CAST(DO.[CampuseeCoverageLevelsID] AS varchar) + '2' + 'A'
				WHEN EM.[LocationName] = 'PW' AND
						(	ISNULL(DO.[OptionBAFFCode1], '') = '2'	) AND
						(
							ISNULL(DO.[ProductBAFFCode1], '') = '1' AND
							ISNULL(DO.[ProductBAFFCode2], '') = '' 	AND
							ISNULL(DO.[ProductBAFFCode3], '') = '3'
							) THEN 'PWD*' + CAST(DO.[CampuseeCoverageLevelsID] AS varchar) + '3' + 'A'
				WHEN EM.[LocationName] = 'PW' AND
						(	ISNULL(DO.[OptionBAFFCode1], '') = '2'	) AND
						(
							ISNULL(DO.[ProductBAFFCode1], '') = '1' AND
							ISNULL(DO.[ProductBAFFCode2], '') = '' 	AND
							ISNULL(DO.[ProductBAFFCode3], '') = ''
							) THEN 'PWD*' + CAST(DO.[CampuseeCoverageLevelsID] AS varchar) + '4' + 'A'
				ELSE DO.[EmployerGroupNumber]
			END
FROM	DataOutPlanePhoebePutney AS DO
		INNER JOIN DataOutSingleBAFFEmployees AS EM	ON	EM.[mapJobsID]	=	DO.[mapJobsID]
													AND	EM.[MapperID]	=	DO.[PersonsMapperID]
WHERE	DO.[mapJobsID] = @intJobsID


SET @varLogMsg = 'EmployerGroupNumber Conversion 4'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 99
		GOTO 	ERRORHANDLER
	END


UPDATE	DO
SET		[EffectiveDateofEnrollment]	=	(
											SELECT	MAX(EC.[CoverageBeginDate])
											FROM	DataOutSingleBAFFEmployeeCoverage AS EC	
											WHERE	EC.[mapJobsID] 	= 	DO.[mapJobsID]
											AND 	EC.[MapperID] 	= 	DO.[PersonsMapperID]
											AND		EC.[ProductsID]	IN	('1', '2', '3')
										)
FROM	DataOutPlanePhoebePutney AS DO
WHERE	DO.[mapJobsID] = @intJobsID


SET @varLogMsg = 'EffectiveDateofEnrollment Conversion'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 99
		GOTO 	ERRORHANDLER
	END


UPDATE	DO
SET		[Region]	=	
			CASE
				WHEN	(
							ISNULL(DO.[ProductBAFFCode1], '') = '1' AND
							ISNULL(DO.[ProductBAFFCode2], '') = '2' AND
							ISNULL(DO.[ProductBAFFCode3], '') = '3'
							) THEN 'MDV0'
				WHEN	(
							ISNULL(DO.[ProductBAFFCode1], '') = '1' AND
							ISNULL(DO.[ProductBAFFCode2], '') = '2' AND
							ISNULL(DO.[ProductBAFFCode3], '') = ''
							) THEN 'MD00'
				WHEN	(
							ISNULL(DO.[ProductBAFFCode1], '') = '1' AND
							ISNULL(DO.[ProductBAFFCode2], '') = '' 	AND
							ISNULL(DO.[ProductBAFFCode3], '') = '3'
							) THEN 'M0V0'
				WHEN	(
							ISNULL(DO.[ProductBAFFCode1], '') = '1' AND
							ISNULL(DO.[ProductBAFFCode2], '') = '' 	AND
							ISNULL(DO.[ProductBAFFCode3], '') = ''
							) THEN 'M000'
				ELSE	DO.[Region]
			END
FROM	DataOutPlanePhoebePutney AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[State] != 'GA'


SET @varLogMsg = 'Region Conversion 1'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 99
		GOTO 	ERRORHANDLER
	END


UPDATE	DO
SET		[Region]	=	
			CASE
				WHEN	(
							ISNULL(DO.[ProductBAFFCode1], '') = '1' AND
							ISNULL(DO.[ProductBAFFCode2], '') = '2' AND
							ISNULL(DO.[ProductBAFFCode3], '') = '3'
							) THEN 'MDV'
				WHEN	(
							ISNULL(DO.[ProductBAFFCode1], '') = '1' AND
							ISNULL(DO.[ProductBAFFCode2], '') = '2' AND
							ISNULL(DO.[ProductBAFFCode3], '') = ''
							) THEN 'MD0'
				WHEN	(
							ISNULL(DO.[ProductBAFFCode1], '') = '1' AND
							ISNULL(DO.[ProductBAFFCode2], '') = '' 	AND
							ISNULL(DO.[ProductBAFFCode3], '') = '3'
							) THEN 'M0V'
				WHEN	(
							ISNULL(DO.[ProductBAFFCode1], '') = '1' AND
							ISNULL(DO.[ProductBAFFCode2], '') = '' 	AND
							ISNULL(DO.[ProductBAFFCode3], '') = ''
							) THEN 'M00'
				WHEN	(
							ISNULL(DO.[ProductBAFFCode1], '') = '' 	AND
							ISNULL(DO.[ProductBAFFCode2], '') = '2' AND
							ISNULL(DO.[ProductBAFFCode3], '') = '3'
							) THEN '0DV'
				WHEN	(
							ISNULL(DO.[ProductBAFFCode1], '') = '' 	AND
							ISNULL(DO.[ProductBAFFCode2], '') = '2'	AND
							ISNULL(DO.[ProductBAFFCode3], '') = ''
							) THEN '0D0'
				WHEN	(
							ISNULL(DO.[ProductBAFFCode1], '') = '' 	AND
							ISNULL(DO.[ProductBAFFCode2], '') = '' 	AND
							ISNULL(DO.[ProductBAFFCode3], '') = '3'
							) THEN '00V'
				ELSE	DO.[Region]
			END
FROM	DataOutPlanePhoebePutney AS DO
		INNER JOIN carPlanePhoebePutney AS car	ON	car.[State]	= 	DO.[State]
												AND	car.[Zip]	=	DO.[Zip]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[State] = 'GA'


SET @varLogMsg = 'Region Conversion 2'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 99
		GOTO 	ERRORHANDLER
	END


UPDATE	DO
SET		[Region]	=	
			CASE
				WHEN	(
							ISNULL(DO.[ProductBAFFCode1], '') = '1' AND
							ISNULL(DO.[ProductBAFFCode2], '') = '2' AND
							ISNULL(DO.[ProductBAFFCode3], '') = '3'
							) THEN 'MDVF'
				WHEN	(
							ISNULL(DO.[ProductBAFFCode1], '') = '1' AND
							ISNULL(DO.[ProductBAFFCode2], '') = '2' AND
							ISNULL(DO.[ProductBAFFCode3], '') = ''
							) THEN 'MDF'
				WHEN	(
							ISNULL(DO.[ProductBAFFCode1], '') = '1' AND
							ISNULL(DO.[ProductBAFFCode2], '') = '' 	AND
							ISNULL(DO.[ProductBAFFCode3], '') = '3'
							) THEN 'MVF'
				WHEN	(
							ISNULL(DO.[ProductBAFFCode1], '') = '1' AND
							ISNULL(DO.[ProductBAFFCode2], '') = '' 	AND
							ISNULL(DO.[ProductBAFFCode3], '') = ''
							) THEN 'MF'
				ELSE	DO.[Region]
			END
FROM	DataOutPlanePhoebePutney AS DO
		LEFT JOIN carPlanePhoebePutney AS car	ON	car.[State]	= 	DO.[State]
												AND	car.[Zip]	=	DO.[Zip]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[State] = 'GA'
AND		car.[Zip] IS NULL


SET @varLogMsg = 'Region Conversion 3'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 99
		GOTO 	ERRORHANDLER
	END


UPDATE	DO
SET		[RegionEffectiveDate]	=	
			CASE
				WHEN	DO.[Region] != EM.[InfoField2] THEN DO.[EffectiveDateofEnrollment]
				ELSE	EM.[InfoField3]
			END
FROM	DataOutPlanePhoebePutney AS DO
		INNER JOIN DataOutSingleBAFFEmployees AS EM	ON	EM.[mapJobsID]	=	DO.[mapJobsID]
													AND	EM.[MapperID]	=	DO.[PersonsMapperID]
WHERE	DO.[mapJobsID] = @intJobsID


SET @varLogMsg = 'RegionEffectiveDate Conversion'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 99
		GOTO 	ERRORHANDLER
	END





/*************************************************************************
BUSINESS RULE
*************************************************************************/
EXEC sp_br_SSN_To_AllNumeric 		@intEmployersID, @intJobsID, 'DataOutPlanePhoebePutney', 'SubscriberSSN'
EXEC sp_br_SSN_To_AllNumeric 		@intEmployersID, @intJobsID, 'DataOutPlanePhoebePutney', 'SSN'

EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutPlanePhoebePutney', 'DOB',							101
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutPlanePhoebePutney', 'EffectiveDateofEnrollment',	1
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutPlanePhoebePutney', 'SubscriberHireDate',			101
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutPlanePhoebePutney', 'RegionEffectiveDate',			1



/*************************************************************************
--RWC
	Customized Formatting Update per TD 1366 Comments on 7/11/2006
*************************************************************************/


-- SSN, set all 00000000 to NULL
UPDATE	DO
SET		[SSN] = NULL
FROM	DataOutPlanePhoebePutney DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[SSN] = '000000000'


-- Format Phone # as nnn/nnn-nnnn
UPDATE	DO
SET		[Phone] = Left(DO.[Phone],3) + '/' + Right(DO.[Phone],8)
FROM	DataOutPlanePhoebePutney DO
WHERE	DO.[mapJobsID] = @intJobsID


-- 
UPDATE	DO
SET		[Language] = DOEAI.[HealthRelatedCode]
FROM	DataOutPlanePhoebePutney DO
		INNER JOIN DataInBAFFEmployeeAdditionalInformation DOEAI
			ON 	DOEAI.[mapJobsID] = DO.[mapJobsID]
			AND	DOEAI.[PersonsMapperID] = DO.[PersonsMapperID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[IsSubscriber] = 1

-- 
UPDATE	DO
SET		[Language] = DODAI.[HealthRelatedCode]
FROM	DataOutPlanePhoebePutney DO
		INNER JOIN DataInBAFFDependentAdditionalInformation DODAI
			ON 	DODAI.[mapJobsID] = DO.[mapJobsID]
			AND	DODAI.[PersonsMapperID] = DO.[PersonsMapperID]
			AND	DODAI.[DependentsMapperID] = DO.[DependentsMapperID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[IsSubscriber] = 0


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	BEGIN
		/*********************************************
		--Flag the New Records with a N
		*********************************************/
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= '',
											@intAddBackTerm		= 0,
											@intAddBackChange	= 0


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 9
				GOTO ERRORHANDLER
			END


		/**********************************************************************************************	
		--		Set Coverage End Date for termed records
		**********************************************************************************************/
		/*
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= '',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'xxxxDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= 'xx',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END
		*/
		
		
		/**********************************************************************************************	
		--				Do not send term
		**********************************************************************************************/
		/*
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOUTxxx',
									@vcColumnName	= 'Fieldxxx',
									@intTimeOrDays	= 0
		*/
	END
	

/**********************************************************************************************	
--				Log the Changes if we are not running in Test Mode
**********************************************************************************************/
EXEC sp_br_ArchiveDataOut	@intEmployersID, 
							@intJobsID,
							@intTestMode,
							@intLogHistory	= 1,
							@intLogErrorsToArchive = 1

IF @@ERROR != 0 
	BEGIN
		SET @intError = 11

		GOTO ERRORHANDLER
	END


/*************************************************************************
HEADER / TRAILER
*************************************************************************/


--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
exec sp_br_ZeroPad	@intEmployersID, 
					@intJobsID

/*
--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = CONVERT(varchar,GetDate(),112)
WHERE 	mapJobsID = @intJobsID
*/

--	UPDATE FILENAME
UPDATE 	mapFileCreator
SET 	[FileName] = 	CAST(MONTH(GETDATE()) AS varchar) 	+ '.' +
						CAST(DAY(GETDATE()) AS varchar) 	+ '.' +
						RIGHT(CAST(YEAR(GETDATE()) AS varchar), 2)
WHERE 	mapJobsID = @intJobsID


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), 
		LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	


IF @@ERROR != 0 
	BEGIN
		SET @intError = 12
		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem with sp_get_Job_Prefs.'
			WHEN 2 THEN 'Error There was a Problem with sp_LogLoad_NoSelect.'
			WHEN 3 THEN 'Error There was a Problem with sp_br_DeleteTablesForJob.'
			WHEN 4 THEN 'Error There was a Problem with sp_Util_AddLinkedServer_WithReturn'
			WHEN 5 THEN 'Error There was a Problem with sp_get_BAFF_CampusConfigTables.'
			WHEN 6 THEN 'Error There was a Problem with sp_get_BAFF_Standard_Tables.'
			WHEN 7 THEN 'Error There was a Problem with sp_br_DynamicMapping.'
			WHEN 8 THEN 'Error There was a Problem with sp_Conversion_ForJobTables.'
			WHEN 9 THEN 'Error There was a Problem with sp_Change_Mark_New_Records.'
			WHEN 10 THEN 'Error There was a Problem with sp_TC_StampTermDate.'
			WHEN 11 THEN 'Error There was a Problem with sp_br_ArchiveDataOut.'
			WHEN 12 THEN 'Error There was a Problem with Update mapFileLoadLog.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO


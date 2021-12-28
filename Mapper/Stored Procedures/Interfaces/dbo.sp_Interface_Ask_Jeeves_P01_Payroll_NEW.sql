   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_Interface_Ask_Jeeves_P01_Payroll]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_Interface_Ask_Jeeves_P01_Payroll]
GO



CREATE PROCEDURE [dbo].[sp_Interface_Ask_Jeeves_P01_Payroll]
			(
				@intEmployersID as int, 
				@intJobsID as int
			)


AS

/******************************************************************
Purpose :   	Interface for Ask Jeeves P01 Payroll.

Inputs  :   	EmployersID, JobID
		
Returns :   	None

History:    	Nathan Johnson		04/27/2004	Created

				Nathan Johnson		02/11/2005	Added formatting for two new fields (PreTaxAmount & PostTaxAmount)
												per the updated spec.

				Thuy Bui			02/21/2005	There are two records for the same deduction code because we did
												the cost mapping during dynamic mapping. We need to do it after that.
												
				Richard W Collins	04/21/2005	Moved the archive step outside the track changes loop

				Thuy Bui			06/29/2005	Document Revision # 2005.06
												Created By: Eric Vaughn
												On: 06/22/2005
												Details: Changed Deduction Amount table to split out codes involving domestic partners to 2 lines.  Since the codes were on the Amount table I removed the Code table.  Also changed Nicole Gallego references to Alison Harris, the new contact person at the client.  Also changed the file transfer method from PLANE to the Secure FTP which we switched to recently.
												Document Revision # 2005.07
												Created By: Eric Vaughn
												On: 06/24/2005
												Details: Changed Deduction Amount table to split out codes involving coverage level 38 (with DP kids) to 2 lines.

Notes:		

*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE @intTestMode			int
DECLARE @intNextYearMode		int
DECLARE @intTrackChanges		int
DECLARE @varLSPrefix			varchar(500)
DECLARE @intLogLoadID			int
DECLARE @intCampusEmployersID		int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 954
	SET 	@intJobsID 			= 506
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
exec sp_get_Job_Prefs						@intEmployersID, 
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
CLEAR MAP ERROR'S TABLE
This will delete the Data Out Tables, and the mapError's Table
*************************************************************************/
EXEC sp_br_DeleteTablesForJob				@intEmployersID, 
											@intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 3
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
LINKED SERVER
Get the Linked Server Info and Link the Server
Get the Prefix to append to the TableName in the rest of this sp
*************************************************************************/
exec sp_Util_AddLinkedServer_WithReturn 	@intEmployersID,
											@intJobsID,
											@varLSPrefix OUTPUT

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 4
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
GET CAMPUS TABLES
*************************************************************************/
exec sp_get_BAFF_CampusConfigTables			@intEmployersID, 
											@intJobsID,
											@varLSPrefix,
											@intCampusEmployersID OUTPUT

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 5
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
GET BAFF STANDARD TABLES
Extract the BAFF Standard Tables From Campus
*************************************************************************/
exec sp_get_BAFF_Standard_Tables			@intEmployersID, 
											@intJobsID,
											@intLogLoadID,
											@varLSPrefix,
											@intNextYearMode,
											@intCampusEmployersID

--Move the Data from Campus to ...50 Tables
exec sp_get_Mapper50_Tables			@intEmployersID,
						@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 6
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
--Call the Dynamic Mapper sp
EXEC sp_br_DynamicMapping					@intEmployersID, 
											@intJobsID, 
											@intLogLoadID, 
											1

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 7
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
		Additional Mapping
*************************************************************************/
/*************************************************************************
		Dependent Count
*************************************************************************/
UPDATE 	DO
SET		[DPKids]	= 
			(
				SELECT	COUNT(D.[DependentsID])
				FROM	Dependents50	AS D	
						INNER JOIN cameeDependentRelation AS DR ON	DR.[eeDependentRelationID]	=	D.[eeDependentRelationID]
																AND	DR.[RelationType]			=	5
				WHERE	D.[mapJobsID]	=	DO.[mapJobsID]
				AND		D.[PersonsID]	=	DO.[PersonsID]
			)
FROM	DataOutAskJeevesP01Payroll AS DO
WHERE	[mapJobsID] = @intJobsID


/*************************************************************************
		Deduction Amount, PreTaxAmount, & DeductionCode
*************************************************************************/
-- Non DP
UPDATE 	DO
SET		[PreTaxAmount] 		= 	CAST(AJ.[PayPeriodCostPre] AS varchar),
		[PostTaxAmount] 	= 	CAST(AJ.[PayPeriodCostPost] AS varchar),
		[DeductionAmount]	=	CAST(AJ.[TotalPayPeriodDeduction] AS varchar),
		[DeductionCode]		=	AJ.[DeductionCode]
FROM	DataOutAskJeevesP01Payroll AS DO
		INNER JOIN carAskJeevesP01PayrollDedAmtCode AS AJ	ON	AJ.[ProductBAFFCode]		=	DO.[ProductBAFFCode]
															AND	AJ.[OptionBAFFCode]			=	DO.[OptionBAFFCode]
															AND	AJ.[eeCoverageLevelsID]		=	DO.[eeCoverageLevelsID]
															AND	AJ.[PayPeriodCostPre]		>	0
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductBAFFCode] NOT IN ('14', '16', '18', '19', '20')
AND		DO.[eeCoverageLevelsID] NOT IN (12, 38, 51)


-- No DP kids
UPDATE 	DO
SET		[PreTaxAmount] 		= 	CAST(AJ.[PayPeriodCostPre] AS varchar),
		[PostTaxAmount] 	= 	CAST(AJ.[PayPeriodCostPost] AS varchar),
		[DeductionAmount]	=	CAST(AJ.[TotalPayPeriodDeduction] AS varchar),
		[DeductionCode]		=	AJ.[DeductionCode]
FROM	DataOutAskJeevesP01Payroll AS DO
		INNER JOIN carAskJeevesP01PayrollDedAmtCode AS AJ	ON	AJ.[ProductBAFFCode]		=	DO.[ProductBAFFCode]
															AND	AJ.[OptionBAFFCode]			=	DO.[OptionBAFFCode]
															AND	AJ.[eeCoverageLevelsID]		=	DO.[eeCoverageLevelsID]
															AND	AJ.[PayPeriodCostPre]		>	0
															AND	AJ.[DepKids]				=	0
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductBAFFCode] NOT IN ('14', '16', '18', '19', '20')
AND		DO.[eeCoverageLevelsID] IN (12, 38, 51)


-- Yes DP kids
UPDATE 	DO
SET		[PreTaxAmount] 		= 	CAST(AJ.[PayPeriodCostPre] AS varchar),
		[PostTaxAmount] 	= 	CAST(AJ.[PayPeriodCostPost] AS varchar),
		[DeductionAmount]	=	CAST(AJ.[TotalPayPeriodDeduction] AS varchar),
		[DeductionCode]		=	AJ.[DeductionCode]
FROM	DataOutAskJeevesP01Payroll AS DO
		INNER JOIN carAskJeevesP01PayrollDedAmtCode AS AJ	ON	AJ.[ProductBAFFCode]		=	DO.[ProductBAFFCode]
															AND	AJ.[OptionBAFFCode]			=	DO.[OptionBAFFCode]
															AND	AJ.[eeCoverageLevelsID]		=	DO.[eeCoverageLevelsID]
															AND	AJ.[PayPeriodCostPre]		>	0
															AND	AJ.[DepKids]				=	1
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[DPKids] > 0
AND		DO.[ProductBAFFCode] NOT IN ('14', '16', '18', '19', '20')
AND		DO.[eeCoverageLevelsID] IN (12, 38, 51)


/*************************************************************************
		Split records w/ coverage level id of 12, 38, & 51 into 2 records
*************************************************************************/
/************************************************************
		Insert the Data into  -- DataOutAskJeevesP01Payroll --
************************************************************/
INSERT	INTO DataOutAskJeevesP01Payroll
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[EmployeeID],
		[Filler2],
		[M],
		[314],
		[Filler5],
		[DeductionCode],
		[Filler7],
		[A],
		[Filler9],
		[PreTaxAmount],
		[Filler11],
		[PostTaxAmount],
		[Filler13],
		[DeductionAmount],
		[ProductsID],
		[OptionsID],
		[eeCoverageLevelsID],
		[ProductBAFFCode],
		[OptionBAFFCode],
		[DPKids],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intLogLoadID,                                             		-- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[PersonsMapperID],                                              -- [PersonsMapperID]
				P.[DependentsMapperID],                                           -- [DependentsMapperID]
				P.[MapperID],                                                     -- [MapperID]
				P.[EmployeeID],                                                   -- [EmployeeID]
				P.[Filler2],                                                      -- [Filler2]
				P.[M],                                                            -- [M]
				P.[314],                                                          -- [314]
				P.[Filler5],                                                      -- [Filler5]
				NULL,                                                			-- [DeductionCode]
				P.[Filler7],                                                      -- [Filler7]
				P.[A],                                                            -- [A]
				P.[Filler9],                                                      -- [Filler9]
				'0.00',                                                 		-- [PreTaxAmount]
				P.[Filler11],                                                     -- [Filler11]
				'0.00',                                                			-- [PostTaxAmount]
				P.[Filler13],                                                     -- [Filler13]
				'0.00',                                              			-- [DeductionAmount]
				P.[ProductsID],                                                   -- [ProductsID]
				P.[OptionsID],                                                    -- [OptionsID]
				P.[eeCoverageLevelsID],                                           -- [eeCoverageLevelsID]
				P.[ProductBAFFCode],                                              -- [ProductBAFFCode]
				P.[OptionBAFFCode],                                               -- [OptionBAFFCode]
				P.[DPKids],                                                       -- [DPKids]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		FROM 	DataOutAskJeevesP01Payroll AS P 
		WHERE	[mapJobsID] = @intJobsID
		AND		[ProductBAFFCode] NOT IN ('14', '16', '18', '19', '20')
		AND		[eeCoverageLevelsID] IN (12, 51)
		)


/************************************************************
		Insert the Data into  -- DataOutAskJeevesP01Payroll --
************************************************************/
INSERT	INTO DataOutAskJeevesP01Payroll
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[EmployeeID],
		[Filler2],
		[M],
		[314],
		[Filler5],
		[DeductionCode],
		[Filler7],
		[A],
		[Filler9],
		[PreTaxAmount],
		[Filler11],
		[PostTaxAmount],
		[Filler13],
		[DeductionAmount],
		[ProductsID],
		[OptionsID],
		[eeCoverageLevelsID],
		[ProductBAFFCode],
		[OptionBAFFCode],
		[DPKids],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intLogLoadID,                                            	 	-- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                    -- [PersonsID]
				P.[PersonsMapperID],                                              -- [PersonsMapperID]
				P.[DependentsMapperID],                                           -- [DependentsMapperID]
				P.[MapperID],                                                     -- [MapperID]
				P.[EmployeeID],                                                   -- [EmployeeID]
				P.[Filler2],                                                      -- [Filler2]
				P.[M],                                                            -- [M]
				P.[314],                                                          -- [314]
				P.[Filler5],                                                      -- [Filler5]
				NULL,                                                			-- [DeductionCode]
				P.[Filler7],                                                      -- [Filler7]
				P.[A],                                                            -- [A]
				P.[Filler9],                                                      -- [Filler9]
				'0.00',                                                 		-- [PreTaxAmount]
				P.[Filler11],                                                     -- [Filler11]
				'0.00',                                                			-- [PostTaxAmount]
				P.[Filler13],                                                     -- [Filler13]
				'0.00',                                              			-- [DeductionAmount]
				P.[ProductsID],                                                   -- [ProductsID]
				P.[OptionsID],                                                    -- [OptionsID]
				P.[eeCoverageLevelsID],                                           -- [eeCoverageLevelsID]
				P.[ProductBAFFCode],                                              -- [ProductBAFFCode]
				P.[OptionBAFFCode],                                               -- [OptionBAFFCode]
				P.[DPKids],                                                       -- [DPKids]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		FROM 	DataOutAskJeevesP01Payroll AS P 
		WHERE	[mapJobsID] = @intJobsID
		AND		[ProductBAFFCode] NOT IN ('14', '16', '18', '19', '20')
		AND		[eeCoverageLevelsID] = 38
		AND		[DPKids] > 0
		)


/*************************************************************************
		Deduction Amount, PreTaxAmount, & DeductionCode
*************************************************************************/
-- No DP kids
UPDATE 	DO
SET		[DeductionAmount]	=	CAST(AJ.[TotalPayPeriodDeduction] AS varchar),
		[PreTaxAmount] 		= 	CAST(AJ.[PayPeriodCostPre] AS varchar),
		[PostTaxAmount] 	= 	CAST(AJ.[PayPeriodCostPost] AS varchar),
		[DeductionCode]		=	AJ.[DeductionCode]
FROM	DataOutAskJeevesP01Payroll AS DO
		INNER JOIN carAskJeevesP01PayrollDedAmtCode AS AJ	ON	AJ.[ProductBAFFCode]		=	DO.[ProductBAFFCode]
															AND	AJ.[OptionBAFFCode]			=	DO.[OptionBAFFCode]
															AND	AJ.[eeCoverageLevelsID]		=	DO.[eeCoverageLevelsID]
															AND	AJ.[PayPeriodCostPost]		>	0
															AND	AJ.[DepKids]				=	0
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductBAFFCode] NOT IN ('14', '16', '18', '19', '20')
AND		DO.[eeCoverageLevelsID] = 12
AND		DO.[DeductionCode] IS NULL


-- No DP kids
UPDATE 	DO
SET		[DeductionAmount]	=	CAST(AJ.[TotalPayPeriodDeduction] AS varchar),
		[PreTaxAmount] 		= 	CAST(AJ.[PayPeriodCostPre] AS varchar),
		[PostTaxAmount] 	= 	CAST(AJ.[PayPeriodCostPost] AS varchar),
		[DeductionCode]		=	AJ.[DeductionCode]
FROM	DataOutAskJeevesP01Payroll AS DO
		INNER JOIN carAskJeevesP01PayrollDedAmtCode AS AJ	ON	AJ.[ProductBAFFCode]		=	DO.[ProductBAFFCode]
															AND	AJ.[OptionBAFFCode]			=	DO.[OptionBAFFCode]
															AND	AJ.[eeCoverageLevelsID]		=	DO.[eeCoverageLevelsID]
															AND	AJ.[PayPeriodCostPost]		>	0
															AND	AJ.[DepKids]				=	0
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductBAFFCode] NOT IN ('14', '16', '18', '19', '20')
AND		DO.[eeCoverageLevelsID] IN (38, 51)
AND		DO.[DeductionCode] IS NULL


-- Yes DP kids
UPDATE 	DO
SET		[DeductionAmount]	=	CAST(AJ.[TotalPayPeriodDeduction] AS varchar),
		[PreTaxAmount] 		= 	CAST(AJ.[PayPeriodCostPre] AS varchar),
		[PostTaxAmount] 	= 	CAST(AJ.[PayPeriodCostPost] AS varchar),
		[DeductionCode]		=	AJ.[DeductionCode]
FROM	DataOutAskJeevesP01Payroll AS DO
		INNER JOIN carAskJeevesP01PayrollDedAmtCode AS AJ	ON	AJ.[ProductBAFFCode]		=	DO.[ProductBAFFCode]
															AND	AJ.[OptionBAFFCode]			=	DO.[OptionBAFFCode]
															AND	AJ.[eeCoverageLevelsID]		=	DO.[eeCoverageLevelsID]
															AND	AJ.[PayPeriodCostPost]		>	0
															AND	AJ.[DepKids]				=	1
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductBAFFCode] NOT IN ('14', '16', '18', '19', '20')
AND		DO.[DPKids] > 0
AND		DO.[eeCoverageLevelsID] IN (38, 51)
AND		DO.[DeductionCode] IS NULL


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
BUSINESS RULE
*************************************************************************/
UPDATE 	DO
SET		[DeductionAmount]	= 	REPLACE(DeductionAmount, '.', '') 	+ '00',
		[PreTaxAmount] 		= 	REPLACE(PreTaxAmount, '.', '') 		+ '00',
		[PostTaxAmount] 	= 	REPLACE(PostTaxAmount, '.', '') 	+ '00'
FROM	DataOutAskJeevesP01Payroll AS DO
WHERE	[mapJobsID] = @intJobsID


/***********************************************************
UPDATE THE TERMINATION RECORDS

Currently this interface does not use track changes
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
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= '',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'CoverageEndDate',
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

		/**********************************************************************************************	
		--				Do not send term
		**********************************************************************************************/
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOUTxxx',
									@vcColumnName	= 'Fieldxxx',
									@intTimeOrDays	= 0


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


/*************************************************************************
BUSINESS RULES
*************************************************************************/
--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
exec sp_br_ZeroPad	@intEmployersID, 
					@intJobsID

/*
--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = CONVERT(varchar,GetDate(),112)
WHERE 	mapJobsID = @intJobsID

--UPDATE FILENAME
UPDATE 	mapFileCreator
SET 	FileName = CONVERT(varchar, GetDate(), 112)
WHERE 	mapJobsID = @intJobsID
*/


/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), LoadSuccess = 1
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


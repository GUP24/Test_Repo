CREATE PROCEDURE stage.sp_Interface_CUTX_P01_Payroll
								(
								@intEmployersID as int, 
								@intJobsID 		as int
								)


AS


/******************************************************************
Purpose :	This Proc will do the interface for CUTX P01 Payroll

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui				08/22/2003

History:	Thuy Bui				08/22/2003	Created

			Thuy Bui				10/03/2003	Modified
												Version 2003.5, See 1.6 in the ISD for detail

			Thuy Bui				11/09/2005	TD #448
												The person ID 503179 - has coverage effective 11/1 with an end date of 
												11/30.  Shannon is expecting to see deduction amounts on this file and 
												cancelled deduction code on the 12/5/2005 file.
												Because of running file out of sequence, this person was on the 10/24/2005
												file but was not sent. When we pulled the data on 10/25/2005, this person
												was not on the file. Therefore, the coverage effective record & the 
												coverage terminated record was not receive. According to the current logic,
												only the terminated record will receive by client.
												Nothing has been changed. Will pull files to test first and will 
												implement code change if neccessary.
												
												Err out record with CoverageBeginDate or CoverageEndDate >= 
												PayrollSnapDate. This is because CoverageEndDate = Nov 30 2005. Is this 
												the case where we will have to check to see if an active record has not 
												sent that we send one? --- yes
Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET 	@intEmployersID	= 17
SET		@intJobsID 		= 402

exec 	dbo.sp_Interface_CUTX_P01_Payroll 	@intEmployersID, 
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

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 17
	SET 	@intJobsID 			= 402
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
		SET		@intError = 2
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
		SET		@intError = 3
		GOTO 	ERRORHANDLER
	END

/*************************************************************************
CLEAR MAP ERROR'S TABLE
This will delete the Data Out Tables, and the mapError's Table
*************************************************************************/
EXEC sp_br_DeleteTablesForJob	@intEmployersID, 
								@intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 4
		GOTO 	ERRORHANDLER
	END

/*************************************************************************
LINKED SERVER
Get the Linked Server Info and Link the Server

Get the Prefix to append to the TableName in the rest of this sp
*************************************************************************/
exec sp_Util_AddLinkedServer_WithReturn @intEmployersID,
										@intJobsID,
										@varLSPrefix OUTPUT

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 5
		GOTO 	ERRORHANDLER
	END

/*************************************************************************
GET CAMPUS TABLES
*************************************************************************/
exec sp_get_BAFF_CampusConfigTables	@intEmployersID, 
									@intJobsID,
									@varLSPrefix,
									@intCampusEmployersID OUTPUT
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 6
		GOTO 	ERRORHANDLER
	END

/*************************************************************************
GET BAFF STANDARD TABLES
Extract the BAFF Standard Tables From Campus
*************************************************************************/
exec sp_get_BAFF_Standard_Tables	@intEmployersID, 
									@intJobsID,
									@intLogLoadID,
									@varLSPrefix,
									@intNextYearMode,
									@intCampusEmployersID,
									0	--Include Pending Records from the App Table


--Move the Data from Campus to ...50 Tables
exec sp_get_Mapper50_Tables			@intEmployersID,
									@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 7
		GOTO 	ERRORHANDLER
	END

/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 8
		GOTO 	ERRORHANDLER
	END

/*************************************************************************
		Remove DeductionCode 6, 13, and 51
*************************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 2
FROM	DataOutCUTXP01Payroll AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[DeductionCode] IN ('6', '13', '51')


/*************************************************************************
		CONVERSION
*************************************************************************/
EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID


UPDATE	DO
SET		[CompanyCode] = 
			CASE [OrgField1ID]
				WHEN '86' THEN 'QNR'
				ELSE 'QNQ'
			END
FROM	DataOutCUTXP01Payroll AS DO
WHERE	[mapJobsID] = @intJobsID


UPDATE	DO
SET		[FileNumber] = CAST(CAST([FileNumber] AS int) AS varchar) + '00'
FROM	DataOutCUTXP01Payroll AS DO
WHERE	[mapJobsID] = @intJobsID


UPDATE	DO
SET		[DeductionAmount] = 
			CASE [DeductionCode]
				WHEN '81' THEN Null
				ELSE CAST((PC.[PayPeriodCostPre] + PC.[PayPeriodCostPost]) AS varchar)
			END,
		[DeductionFactor] = 
			CASE [DeductionCode]
				WHEN '81' THEN 
					CASE 
						WHEN CAST([Volume] AS float) = 0 THEN Null
						ELSE PC.[Volume]
					END
				ELSE Null
			END
FROM	DataOutCUTXP01Payroll AS DO
		INNER JOIN PersonCoverage50 AS PC
			ON	PC.[mapJobsID] 	= DO.[mapJobsID]
			AND	PC.[PersonsID]	= DO.[PersonsID]
			AND PC.[ProductsID] = DO.[CampusProductsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[CoverageEndDate] IS NULL


/**********************************************************************************************	
		Err out record with CoverageBeginDate or CoverageEndDate >= PayrollSnapDate
**********************************************************************************************/
DECLARE	@dteForSP 	AS datetime
DECLARE	@varReturn	AS varchar(50)

--See what date we should be using for the consolidation
exec	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'ConsolidatePlusMonth', @varReturn OUTPUT

IF	@varReturn IS NOT NULL
	BEGIN
		IF	ISNUMERIC(@varReturn) = 1 
			SET	@dteForSP = DATEADD(m,CAST(@varReturn as int),GetDate())
		ELSE
			BEGIN
				SET		@intError = 2
				GOTO 	ERRORHANDLER
			END
	END
ELSE
	BEGIN
		exec	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'ConsolidatePlusDay', @varReturn OUTPUT

		IF	@varReturn IS NOT NULL
			BEGIN
				IF	ISNUMERIC(@varReturn) = 1 
					SET	@dteForSP = DATEADD(d,CAST(@varReturn as int),GetDate())
				ELSE
					BEGIN
						SET		@intError = 2
						GOTO 	ERRORHANDLER
					END
			END
		ELSE
			BEGIN
				exec	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'ConsolidatePayroll', @varReturn OUTPUT

				IF	@varReturn IS NOT NULL
					BEGIN
						IF	ISNUMERIC(@varReturn) = 1 
							SELECT	TOP 1 @dteForSP = CAL.[PayrollSnapDate]
							FROM  	camPayCalendar AS CAL
							 		INNER JOIN camPayCycle CYC ON CAL.[PayCycleID] = CYC.[PayCycleID]
							WHERE 	CYC.[EmployerKey] = @varReturn
							AND  	PayrollFeedDate <= GetDate()
							ORDER BY 
									PayrollFeedDate DESC
						ELSE
							BEGIN
								SET		@intError = 2
								GOTO 	ERRORHANDLER
							END
					END
				ELSE
					SET	@dteForSP = GetDate()
			END
	END


-- A tilda prior to the code indicates that this deduction has been canceled
-- (coverage end date has a valid value) for this employee
UPDATE	DO
SET		[DeductionCode] = '~' + DO.[DeductionCode],
		[DeductionAmount] = Null
FROM	DataOutCUTXP01Payroll AS DO
		INNER JOIN ArchiveDataOutCUTXP01Payroll AS ADO	ON	ADO.[mapJobsID]			= 	DO.[mapJobsID]
														AND	ADO.[MapperID] 			= 	DO.[MapperID]
														AND	ADO.[ProductBAFFCode] 	= 	DO.[ProductBAFFCode]
														AND	(
																ADO.[ErrorFlag]		IS	NULL OR		--	Active sent
																ISNULL(ADO.[ErrorFlag], 0) = 5		--	Still not good to send
															)
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[DeductionCode] != '81'
AND		DO.[CoverageEndDate] IS NOT NULL
AND		(
			CAST(ISNULL(DO.[CoverageEndDate], '') AS datetime) 		>= 	@dteForSP OR
			CAST(ISNULL(DO.[CoverageBeginDate], '') AS datetime) 	>= 	@dteForSP
		)


UPDATE	DO
SET		[DeductionCode] = '~' + DO.[DeductionCode],
		[DeductionAmount] = Null,
		[DeductionFactor] = Null
FROM	DataOutCUTXP01Payroll AS DO
		INNER JOIN ArchiveDataOutCUTXP01Payroll AS ADO	ON	ADO.[mapJobsID]			= 	DO.[mapJobsID]
														AND	ADO.[MapperID] 			= 	DO.[MapperID]
														AND	ADO.[ProductBAFFCode] 	= 	DO.[ProductBAFFCode]
														AND	(
																ADO.[ErrorFlag]		IS	NULL OR		--	Active sent
																ISNULL(ADO.[ErrorFlag], 0) = 5		--	Still not good to send
															)
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[DeductionCode] = '81'
AND		DO.[CoverageEndDate] IS NOT NULL


-- Initialize to 'Y'
UPDATE	DO
SET		[CancelGTLCoverageCalc] = 'Y',
		[CancelGTLInsuranceCalc] = 'Y'
FROM	DataOutCUTXP01Payroll AS DO
WHERE	DO.[mapJobsID] = @intJobsID


-- If ProductID 13 is in effect, set to N
UPDATE	NotProd13
SET		[CancelGTLCoverageCalc] =
			CASE 
				WHEN Prod13.[CoverageEndDate] IS NULL THEN 'N'
				ELSE NotProd13.[CancelGTLCoverageCalc]
			END,
		[CancelGTLInsuranceCalc] =
			CASE 
				WHEN Prod13.[CoverageEndDate] IS NULL THEN 'N'
				ELSE NotProd13.[CancelGTLInsuranceCalc]
			END
FROM	DataOutCUTXP01Payroll AS NotProd13
		INNER JOIN DataOutCUTXP01Payroll AS Prod13
			ON	Prod13.[mapJobsID] 	= NotProd13.[mapJobsID]
			AND	Prod13.[MapperID]	= NotProd13.[MapperID]
WHERE	NotProd13.[mapJobsID] = @intJobsID
AND		NotProd13.[ProductBAFFCode] != '13'
AND		Prod13.[ProductBAFFCode] = '13'


UPDATE	DO
SET		[DeductionCode] =
			CASE
				WHEN LEFT(DO.[DeductionCode], 1) = '~' THEN DO.[DeductionCode]
				ELSE '~' + DO.[DeductionCode]
			END,
		[DeductionAmount] = Null
FROM	DataOutCUTXP01Payroll AS DO
		INNER JOIN ArchiveDataOutCUTXP01Payroll AS ADO	ON	ADO.[mapJobsID]			= 	DO.[mapJobsID]
														AND	ADO.[MapperID] 			= 	DO.[MapperID]
														AND	ADO.[ProductBAFFCode] 	= 	DO.[ProductBAFFCode]
														AND	(
																ADO.[ErrorFlag]		IS	NULL OR		--	Active sent
																ISNULL(ADO.[ErrorFlag], 0) = 5		--	Still not good to send
															)
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[DeductionCode] != '81'
AND		CAST(ISNULL(DO.[DeductionAmount], 0) AS float) = 0


UPDATE	DO
SET		[DeductionCode] =
			CASE
				WHEN LEFT(DO.[DeductionCode], 1) = '~' THEN DO.[DeductionCode]
				ELSE '~' + DO.[DeductionCode]
			END,
		[DeductionAmount] = Null,
		[DeductionFactor] = Null
FROM	DataOutCUTXP01Payroll AS DO
		INNER JOIN ArchiveDataOutCUTXP01Payroll AS ADO	ON	ADO.[mapJobsID]			= 	DO.[mapJobsID]
														AND	ADO.[MapperID] 			= 	DO.[MapperID]
														AND	ADO.[ProductBAFFCode] 	= 	DO.[ProductBAFFCode]
														AND	(
																ADO.[ErrorFlag]		IS	NULL OR		--	Active sent
																ISNULL(ADO.[ErrorFlag], 0) = 5		--	Still not good to send
															)
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[DeductionCode] = '81'
AND		CAST(ISNULL(DO.[DeductionFactor], 0) AS float) = 0


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 9
		GOTO 	ERRORHANDLER
	END

/*************************************************************************
BUSINESS RULE
*************************************************************************/


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	exec sp_TrackChanges_CUTX_P01_Payroll	@intEmployersID, 
											@intJobsID, 
											@intTestMode, 
											@intLogLoadID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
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
			WHEN 2 THEN 'Error getting mapJob Pref Information'
			WHEN 3 THEN 'Error getting the Log Log ID'
			WHEN 4 THEN 'Error Deleting the Error Table'
			WHEN 5 THEN 'Error getting the Linked Server Information'
			WHEN 6 THEN 'Error getting the Campus Config Table and Campus EmployersID'
			WHEN 7 THEN 'Error getting the BAFF 4.0 Standard Campus Tables'
			WHEN 8 THEN 'Error getting the DataOut BAFF 4.0 Standard data'
			WHEN 9 THEN 'Error performing the BAFF 4.0 Standard Conversions'
			WHEN 10 THEN 'Error performing the Track Changes'
			WHEN 11 THEN 'Error updating the Trailer Record'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go

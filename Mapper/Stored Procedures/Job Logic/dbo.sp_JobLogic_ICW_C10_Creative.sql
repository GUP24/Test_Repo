CREATE PROCEDURE stage.sp_JobLogic_ICW_C10_Creative
	(  
		@intEmployersID  	as int,   
		@intJobsID    		as int,  
		@intLogLoadID  		as int,  
		@intTestMode  		as int,  
		@intAuditMode  		as int,  
		@intTrackChanges	as int  
	)  

AS

/******************************************************************
Purpose :	This Proc will run Job specific logic for the Proprietary data feed from **Employer** to **Carrier**

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Thuy Bui		06/30/3006

History:	
			Richard W Collins		01/10/2005	Modified
												Moved archive data out outside of track changes conditional if/then
												per Thuy Bui

			Richard W Collins		02/02/2005	Modified
												Removed termination logic from the interface per TD #3053

			Thuy Bui				04/12/2005	Added column Notes per ISD
			
			Thuy Bui				04/20/2005	If member terminates coverage, then the Deduction Amount needs to be zero '0'.  
												I think is something that keeps on getting lost when a change is made to 
												the file.  It worked fine in the test files.

												Also, do not map eeeventsid to the Notes column if not in the ISD.  
												Leave blank if not being mapped.  This was not an issue in the test files.
			
			Thuy Bui				12/16/2005	TD #787
												ICW-C10-Creative Benefits: Old addresses sent on terminations 
												
			Thuy Bui				01/20/2006	TD #991

			Anthony Bowman			04/24/2006	TD #2962
												ICW C10 Creative - 589 - date format incorrect in production file

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 25
SET		@intJobsID 			= 589
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_ICW_C10_Creative]	@intEmployersID, 
													@intJobsID,
													@intLogLoadID,
													@intTestMode,
													@intAuditMode,
													@intTrackChanges
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)

/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 25
	SET		@intJobsID 			= 589
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/

SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_ICW_C10_Creative'

/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'Dynamic Mapping'

EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1
							


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
		Additional Mapping (if any)
*************************************************************************/
/*************************************************************************
		Notes
*************************************************************************/
UPDATE	DO
SET		[Notes] = NULL
FROM	DataOutICWC10CreativeSubscriber AS DO
		INNER JOIN ArchiveDataOutICWC10CreativeSubscriber AS ADO	ON	ADO.[mapJobsID]			=	DO.[mapJobsID]
																	AND	ADO.[MapperID]			=	DO.[MapperID]
																	AND	ADO.[ProductBAFFCode]	=	DO.[ProductBAFFCode]
																	AND	ADO.[ElectedAmount]		=	DO.[ElectedAmount]
WHERE	DO.[mapJobsID] = @intJobsID


/*************************************************************************
CONVERSION
*************************************************************************/
SET @varLogMsg = 'Conversions'

EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID
								
	

							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
		Also, do not map eeeventsid to the Notes column if not in the ISD.  
		Leave blank if not being mapped.  This was not an issue in the test files.
*************************************************************************/
UPDATE	DO
SET		[Notes] = NULL
FROM	DataOutICWC10CreativeSubscriber AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		ISNUMERIC(DO.[Notes]) = 1
AND		DO.[Notes] NOT IN
		(
			SELECT	DISTINCT
					C.[CodeValue]
			FROM	Conversion AS C 	
			WHERE	C.[mapJobsID] 	= 	DO.[mapJobsID]
			AND		C.[ColumnName]	=	'Notes'
		)


/***********************************************************
		CoverageStartDate must be plan year start date or greater
		If CoverageChangeDate = CoverageStartDate then blank else CoverageChangeDate
***********************************************************/
UPDATE	DO
SET		[ElectionEffectiveDate] = 
			CASE
				WHEN CAST(DO.[ElectionEffectiveDate] AS datetime) < CAST(PROD.[ProductPlanStartDate] AS datetime) THEN PROD.[ProductPlanStartDate]
				ELSE DO.[ElectionEffectiveDate]
			END
FROM	DataOutICWC10CreativeSubscriber AS DO
		INNER JOIN camEmployers AS E ON		E.[EmployerKey]		=	CAST(DO.[mapEmployersID] AS varchar)
		INNER JOIN camProducts AS PROD 	ON	PROD.[EmployersID]	=	E.[EmployersID]
										AND	PROD.[EmployerKey]	=	DO.[ProductBAFFCode]
		
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductBAFFCode] = '19'


UPDATE	DO
SET		[ElectionEffectiveDate] = 
			CASE
				WHEN CAST(DO.[ElectionEffectiveDate] AS datetime) < CAST(PROD.[ProductPlanStartDate] AS datetime) THEN PROD.[ProductPlanStartDate]
				ELSE DO.[ElectionEffectiveDate]
			END
FROM	DataOutICWC10CreativeSubscriber AS DO
		INNER JOIN camEmployers AS E ON		E.[EmployerKey]		=	CAST(DO.[mapEmployersID] AS varchar)
		INNER JOIN camProducts AS PROD 	ON	PROD.[EmployersID]	=	E.[EmployersID]
										AND	PROD.[EmployerKey]	=	DO.[ProductBAFFCode]
		
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductBAFFCode] = '20'


UPDATE	DO
SET		[ElectionChangeDate] = 
			CASE
				WHEN CAST(DO.[ElectionChangeDate] AS datetime) = CAST(DO.[ElectionEffectiveDate] AS datetime) THEN NULL
				ELSE DO.[ElectionChangeDate]
			END
FROM	DataOutICWC10CreativeSubscriber AS DO
WHERE	DO.[mapJobsID] = @intJobsID


/*************************************************************************
BUSINESS RULE
*************************************************************************/
SET @varLogMsg = 'Business Rules'

EXEC sp_br_SSN_To_AllNumeric 	@intEmployersID, @intJobsID, 'DataOutICWC10CreativeSubscriber', 'SSN'


exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC10CreativeSubscriber', 'DepositDate',				101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC10CreativeSubscriber', 'DateOfBirth',				101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC10CreativeSubscriber', 'HireDate',					101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC10CreativeSubscriber', 'TermDate',					101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC10CreativeSubscriber', 'EmploymentEffectiveDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC10CreativeSubscriber', 'ElectionEffectiveDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC10CreativeSubscriber', 'ElectionChangeDate',		101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC10CreativeSubscriber', 'ElectionEndDate',			101

EXEC sp_br_Chop_Field			@intEmployersID, @intJobsID, 'DataOutICWC10CreativeSubscriber', 'EmailAddress', 80


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	BEGIN
		/*********************************************
				Flag the New Records with a N
		*********************************************/
		SET @varLogMsg = 'sp_Change_Mark_New_Records'
		
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= 
												'
												AND A.[BenefitNo] = B.[BenefitNo]
												',
											@intAddBackTerm		= 1,
											@intAddBackChange	= 0

											
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
		

		/**********************************************************************************************	
				Set Coverage End Date for termed records
		**********************************************************************************************/
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutICWC10CreativeSubscriber',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'ElectionEndDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '19',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101


		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutICWC10CreativeSubscriber',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'ElectionEndDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '20',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101


		/**********************************************************************************************	
				Do not send term
		**********************************************************************************************/
		SET @varLogMsg = 'Do not send term'

		/**********************************************************************************************	
				Do not send term
				Regina Brisben <rbrisben>, 3/1/2005: 
				By the way, I still need to send a test file to the carrier with terminated employees on it. 
				Once you have the 2004 terms removed let me know when I can enter new test cases in PFix.
		**********************************************************************************************/
		UPDATE	DO
		SET		[ErrorFlag] = 1
		FROM	DataOutICWC10CreativeSubscriber AS DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[ElectionEndDate] IS NOT NULL
		AND		CAST(DO.[ElectionEndDate] AS datetime) < '01/01/2005'


		/**********************************************************************************************	
				Do not send term more than once
		**********************************************************************************************/
		UPDATE	DO
		SET		[ErrorFlag] = 98
		FROM	DataOutICWC10CreativeSubscriber AS DO
				INNER JOIN ArchiveDataOutICWC10CreativeSubscriberHistory AS ADO
					ON 	ADO.[mapJobsID] 					= 	DO.[mapJobsID]
					AND	ADO.[MapperID] 						= 	DO.[MapperID]
					AND	ADO.[ProductBAFFCode] 				= 	DO.[ProductBAFFCode]
					AND	ISNULL(ADO.[ElectionEndDate], '') 	= 	ISNULL(DO.[ElectionEndDate], '')
					AND	ADO.[ErrorFlag] IS NULL
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
		AND		DO.[ElectionEndDate] IS NOT NULL
		
		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
			END
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
	END

	

	

/*************************************************************************
	Date Formatting for Terms added back (if needed)
*************************************************************************/
--EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'DependentCareEligDate',				999, 	0

/*
SET @varLogMsg = 'Term add-back Formatting'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Term add-back Formatting'
*/


/*************************************************************************
		If member terminates coverage, then the Deduction Amount needs to be zero '0'.  
		I think is something that keeps on getting lost when a change is made to 
		the file.  It worked fine in the test files.
*************************************************************************/
UPDATE	DO
SET		[DeductionAmount] = '0'
FROM	DataOutICWC10CreativeSubscriber AS DO
WHERE	[mapJobsID] = @intJobsID
AND		(
			[ElectionEndDate] IS NOT NULL OR
			ISNULL([ActionFlag], '') LIKE 'T%'
		)


/**********************************************************************************************	
		Do not pull any termination or cancellation record prior to 1/1/2006.
**********************************************************************************************/
DECLARE	@dtProductPlanStartDate	AS datetime

SET	@dtProductPlanStartDate = CAST('01/01/2006' AS datetime)

UPDATE	DO
SET		[ErrorFlag] = 991
FROM	DataOutICWC10CreativeSubscriber AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[TermDate] IS NOT NULL
AND		CAST([TermDate] AS datetime) < @dtProductPlanStartDate	
		

UPDATE	DO
SET		[ErrorFlag] = 991
FROM	DataOutICWC10CreativeSubscriber AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[ElectionEndDate] IS NOT NULL
AND		CAST([ElectionEndDate] AS datetime) < @dtProductPlanStartDate	
		

/**********************************************************************************************	
		ICW-C10-Creative Benefits: Old addresses sent on terminations 
**********************************************************************************************/
UPDATE	DO
SET		[OrgField1ID] 					= 	ORG.[OrgField1ID],
		[CampusEmployersLocationID]		=	P.[EmployersLocationID],
		[DepositDate]					=	PROD.[ProductPlanStartDate],
		[DateOfBirth]					=	P.[DateOfBirth],
		[HireDate]						=	P.[HireDate],
		[TermDate]						=	P.[TerminationDate],
		[EmploymentEffectiveDate]		=
			CASE
				WHEN ISNULL(PROD.[ProductPlanStartDate],'') > ISNULL(P.[HireDate],'') THEN PROD.[ProductPlanStartDate]
				ELSE ISNULL(P.[HireDate],'')
			END,
		[DivisionNo]					=	P.[EmployersLocationID],
		[SSN]							=	P.[SSN],
		[FirstName]						=	P.[FirstName],
		[LastName]						=	P.[LastName],
		[MiddleName]					=	P.[MiddleName],
		[Address1]						=	P.[Address],
		[Address2]						=	P.[Address2],
		[City]							=	P.[City],
		[State]							=	P.[State],
		[PostalCode]					=	P.[Zip],
		[Country]						=	P.[Country],
		[HomePhoneNumber]				=	P.[HomePhone],
		[FaxNumber]						=	P.[Fax],
		[EmailAddress]					=	P.[Email]
FROM	DataOutICWC10CreativeSubscriber AS DO
		INNER JOIN Persons50 AS P 								ON	P.[mapJobsID]				=	DO.[mapJobsID]
																AND	P.[MapperID]				=	DO.[MapperID]
		INNER JOIN camEmployersLocation AS EL 					ON 	EL.[EmployersID] 			= 	P.[EmployersID]
																AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
																AND EL.[LocationFlag] 			= 	0
		INNER JOIN ConsolidatedPendingPersCoverage50 	AS PC	ON 	PC.[EmployersID] 			= 	P.[EmployersID]
																AND	PC.[PersonsID] 				= 	P.[PersonsID]
		INNER JOIN camProducts 			AS PROD 				ON 	PROD.[EmployersID] 			= 	PC.[EmployersID]
																AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
																AND	PROD.[EmployerKey] 			IN 	('19', '20')	
																AND	PROD.[EmployerKey]			=	DO.[ProductBAFFCode]
		INNER JOIN camOptions 			AS OPT					ON 	OPT.[EmployersID] 			= 	PC.[EmployersID]	
																AND OPT.[ProductsID]			= 	PC.[ProductsID]
																AND OPT.[OptionsID] 			= 	PC.[OptionsID]
		LEFT JOIN PersonOrgValue50 	AS ORG						ON 	ORG.[EmployersID] 			= 	P.[EmployersID]
																AND	ORG.[PersonsID] 			= 	P.[PersonsID]
		INNER JOIN camOrgFieldsValues31 AS CORG					ON	CORG.[EmployersID] 			= 	ORG.[EmployersID]
																AND	CORG.[OrgFieldID] 			= 	ORG.[OrgField1ID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		ISNULL(DO.[ActionFlag], '') LIKE 'T%'
							
							
/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID

UPDATE	DO
SET		[ElectionChangeDate] = 
			CASE
				WHEN CAST(DO.[ElectionChangeDate] AS datetime) = CAST(DO.[ElectionEffectiveDate] AS datetime) THEN NULL
				ELSE DO.[ElectionChangeDate]
			END
FROM	DataOutICWC10CreativeSubscriber AS DO
WHERE	DO.[mapJobsID] = @intJobsID


/*************************************************************************
	Date Formatting for Terms added back (if needed)
	TD #2962 - Anthony Bowman
		ICW C10 Creative - 589 - date format incorrect in production file
	*************************************************************************/
	exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC10CreativeSubscriber', 'DepositDate',				101
	exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC10CreativeSubscriber', 'DateOfBirth',				101
	exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC10CreativeSubscriber', 'HireDate',					101
	exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC10CreativeSubscriber', 'TermDate',					101
	exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC10CreativeSubscriber', 'EmploymentEffectiveDate',	101
	exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC10CreativeSubscriber', 'ElectionEffectiveDate',	101
	exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC10CreativeSubscriber', 'ElectionChangeDate',		101
	exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC10CreativeSubscriber', 'ElectionEndDate',			101


/*************************************************************************
HEADER / TRAILER
*************************************************************************/


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 10 THEN 'Error at ' + @varLogMsg
			ELSE 'General Error at #' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go

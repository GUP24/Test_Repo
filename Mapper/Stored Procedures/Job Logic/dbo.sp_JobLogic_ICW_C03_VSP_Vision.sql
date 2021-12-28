CREATE PROCEDURE stage.sp_JobLogic_ICW_C03_VSP_Vision
	(  
		@intEmployersID  	as int,   
		@intJobsID    		as int,  
		@intLogLoadID  		as int,  
		@intTestMode  		as int,  
		@intAuditMode  		as int,  
		@intTrackChanges  	as int  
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

Authors	:	Thuy Bui		06/30/2006

History:	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 25
SET		@intJobsID 			= 276
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_ICW_C03_VSP_Vision]	@intEmployersID, 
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

DECLARE	@varTableName		varchar(255)

/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 25
	SET		@intJobsID 			= 276
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/

SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_ICW_C03_VSP_Vision'


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'sp_DATAOUT_ICW_C03_VSP'

exec sp_DATAOUT_ICW_C03_VSP			@intEmployersID, 
									@intJobsID,
									@intLogLoadID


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
BUSINESS RULE
*************************************************************************/
SET @varLogMsg = 'Business Rules'

DECLARE	@varTableNameD			varchar(100)


SET	@varTableName = 'DataOutICWC03VSPSubscriber'
SET	@varTableNameD = 'DataOutICWC03VSPDependent'

exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, @varTableName, 	'SSN'

exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, @varTableNameD, 	'SubscriberSSN'
exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, @varTableNameD, 	'DependentSSN'

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 	'DateOfBirth',			112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 	'CoverageBeginDate',	112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 	'CoverageEndDate',		112

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableNameD, 	'DateOfBirth',			112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableNameD, 	'CoverageBeginDate',	112
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableNameD, 	'CoverageEndDate',		112

exec sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 	'Phone', '-', ''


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
											@vcAdditionalClause	= '',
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
		
		SET	@varTableName = 'DataOutICWC03VSPSubscriber'

		EXEC dbo.sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
										@intJobsID 				= @intJobsID,
										@varTableName			= @varTableName,
										@varActionFlag			= 'T',
										@varDOFieldName			= 'CoverageEndDate',
										@intCoverageDate		= 1,
										@varCampusVersionTable	= '45',
										@varDateMinus1Day		= 'CoverageBeginDate',
										@varProductEmployerKey	= '1',
										@varDateForNulls		= @varValue,
										@intConvertDateFormat	= 112,
										@TermOnly				= 1,
										@intUseEmployerKey		= 0


		SET	@varTableName = 'DataOutICWC03VSPDependent'

		EXEC dbo.sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
										@intJobsID 				= @intJobsID,
										@varTableName			= @varTableName,
										@varActionFlag			= 'T',
										@varDOFieldName			= 'CoverageEndDate',
										@intCoverageDate		= 2,
										@varCampusVersionTable	= '45',
										@varDateMinus1Day		= 'CoverageBeginDate',
										@varProductEmployerKey	= '1',
										@varDateForNulls		= @varValue,
										@intConvertDateFormat	= 112,
										@TermOnly				= 1,
										@intUseEmployerKey		= 0


		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC03VSPSubscriber', 'CoverageEndDate',	112
		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC03VSPDependent', 'CoverageEndDate',	112


		/**********************************************************************************************	
				Do not send term
		**********************************************************************************************/
		SET @varLogMsg = 'Do not send term'

		UPDATE	DO
		SET		ErrorFlag = 1
		FROM	DataOutICWC03VSPSubscriber DO
				INNER JOIN ArchiveDataOutICWC03VSPSubscriber ADO	ON 	DO.mapJobsID 	= 	ADO.mapJobsID
																	AND	DO.MapperID 	= 	ADO.MapperID
		WHERE	DO.mapJobsID = @intJobsID
		-- AND		DO.ActionFlag IS NULL
		AND		DO.ErrorFlag IS NULL
		AND		(
					DATEDIFF(d, CAST(DO.CoverageEndDate as datetime), CAST(ADO.CoverageEndDate as datetime)) = 0
					AND	DO.CoverageEndDate IS NOT NULL
					AND	ADO.CoverageEndDate IS NOT NULL
				)


		/**********************************************************************************************	
		--		Error the records that we have already sent as Termd - Dependent
		**********************************************************************************************/
		UPDATE	DO
		SET		ErrorFlag = 1
		FROM	DataOutICWC03VSPDependent DO
				INNER JOIN ArchiveDataOutICWC03VSPDependent ADO	ON 	DO.mapJobsID 	= 	ADO.mapJobsID
																AND	DO.MapperID 	= 	ADO.MapperID
		WHERE	DO.mapJobsID = @intJobsID
		-- AND		DO.ActionFlag IS NULL
		AND		DO.ErrorFlag IS NULL
		AND		(
					DATEDIFF(d, CAST(DO.CoverageEndDate as datetime), CAST(ADO.CoverageEndDate as datetime)) = 0
					AND	DO.CoverageEndDate IS NOT NULL
					AND	ADO.CoverageEndDate IS NOT NULL
				)
		
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
	END
	

/**********************************************************************************************	
		TD #785, ICW-C03-VSP: Old addresses sent on terminations
**********************************************************************************************/
UPDATE	DO
SET		[SSN]			=	P.[SSN],                                                        -- [SSN]
		[LastName]		=	P.[LastName],                                                   -- [LastName]
		[FirstName]		=	P.[FirstName],                                                  -- [FirstName]
		[Gender]		=	CAST(P.[eeGenderID] AS varchar),                                -- [Gender]
		[DateOfBirth]	=	CAST(P.[DateOfBirth] AS varchar),                               -- [DateOfBirth]
		[Address]		=	P.[Address],                                                    -- [Address]
		[Address2]		=	P.[Address2],                                                   -- [Address2]
		[City]			=	P.[City],                                                       -- [City]
		[State]			=	P.[State],                                                      -- [State]
		[Zip]			=	P.[Zip],                                                        -- [Zip]
		[Phone]			=	P.[HomePhone],                                                  -- [Phone]
		[Country]		=	P.[Country]                                                    -- [Country]
FROM 	DataOutICWC03VSPSubscriber AS DO
		INNER JOIN Persons45 P	ON	P.[mapJobsID]	=	DO.[mapJobsID]
								AND	P.[MapperID]	=	DO.[MapperID]
WHERE 	DO.mapJobsID = @intJobsID
AND		ISNULL(DO.[ActionFlag], '') LIKE 'T%'


UPDATE	DO
SET		[SubscriberSSN]	=	P.[SSN],                                                        -- [SSN]
		[LastName]		=	D.[LastName],                                                   -- [LastName]
		[FirstName]		=	D.[FirstName],                                                  -- [FirstName]
		[Gender]		=	CAST(D.[eeGenderID] AS varchar),                                -- [Gender]
		[DateOfBirth]	=	CAST(D.[DateOfBirth] AS varchar),                               -- [DateOfBirth]
		[DependentSSN]	=	D.[SSN]
FROM 	DataOutICWC03VSPDependent AS DO
		INNER JOIN Persons45 P		ON	P.[mapJobsID]	=	DO.[mapJobsID]
									AND	P.[MapperID]	=	DO.[MapperID]
		INNER JOIN Dependents45	D	ON 	D.[mapJobsID]	=	P.[mapJobsID]
									AND	D.PersonsID 	= 	P.PersonsID
WHERE 	DO.mapJobsID = @intJobsID
AND		ISNULL(DO.[ActionFlag], '') LIKE 'T%'


/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
SET	@varTableName = 'DataOutICWC03VSPSubscriber'
SET	@varTableNameD = 'DataOutICWC03VSPDependent'

exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, @varTableName, 	'SSN'

exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, @varTableNameD, 	'SubscriberSSN'
exec sp_br_SSN_To_AllNumeric	@intEmployersID, @intJobsID, @varTableNameD, 	'DependentSSN'

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 	'DateOfBirth',			112

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableNameD, 	'DateOfBirth',			112

exec sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 	'Phone', '-', ''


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

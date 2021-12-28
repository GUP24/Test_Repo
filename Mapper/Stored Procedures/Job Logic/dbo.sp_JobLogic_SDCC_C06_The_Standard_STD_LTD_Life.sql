CREATE PROCEDURE stage.sp_JobLogic_SDCC_C06_The_Standard_STD_LTD_Life
        (  
		        @intEmployersID  as int,   
		        @intJobsID    as int,  
		        @intLogLoadID  as int,  
		        @intTestMode  as int,  
		        @intAuditMode  as int,  
		        @intTrackChanges  as int  
        )  


AS


/******************************************************************
Purpose :	This Proc will run Job specific logic for the Proprietary
			data feed from SDCC to The Standard for STD/LTD and Life

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		07/10/2006	TD #1413 (BAEDI) and ITG #39198

History:	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 92
SET		@intJobsID 			= 921
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_SDCC_C06_The_Standard_STD_LTD_Life]	@intEmployersID, 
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

	SET 	@intEmployersID		= 92
	SET		@intJobsID 			= 921
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_SDCC_C06_The_Standard_STD_LTD_Life'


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
		Deceased Date
*************************************************************************/
SET @varLogMsg = 'Update Deceased Date'

UPDATE	DO
SET		[DeceasedDate]	=	P.[DeathDate]
FROM	DataOutSDCCC06Detail DO
		INNER JOIN	Persons50	P
			ON		P.[mapJobsID]	=	DO.[mapJobsID]
			AND		P.[PersonsID] 	=	DO.[PersonsID]
			AND		P.[eePersonStatusID] = 2
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
	


/*************************************************************************
		Terminated Date
*************************************************************************/
SET @varLogMsg = 'Update Terminated Date'

UPDATE	DO
SET		[TerminationDate]	=	P.[TerminationDate]
FROM	DataOutSDCCC06Detail DO
		INNER JOIN	Persons50	P
			ON		P.[mapJobsID]	=	DO.[mapJobsID]
			AND		P.[PersonsID] 	=	DO.[PersonsID]
			AND		P.[eePersonStatusID] in (1, 6, 13, 15, 16)
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
	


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
	Customized Logic for SDCC C06
*************************************************************************/

/*************************************************************************
	Prior Earnings
*************************************************************************/

SET @varLogMsg = 'Update Prior Earnings'

UPDATE		DO
SET			[PriorEarnings]	=	CASE WHEN ADO.[AdditionalInformation] != PSV.[Salary2Value]
									THEN ADO.[AdditionalInformation]
									ELSE PSV.[Salary2Value]
								END
FROM		DataOutSDCCC06Detail DO
				INNER JOIN 	ArchiveDataOutSDCCC06Detail ADO
					ON		ADO.[mapJobsID] 	= 	DO.[mapJobsID]
					AND		ADO.[PersonsID]		= 	DO.[PersonsID]
				INNER JOIN	Persons50	P
					ON		P.[mapJobsID]		=	DO.[mapJobsID]
					AND		P.[PersonsID] 		=	DO.[PersonsID]
				INNER JOIN	PersonSalaryValue50 PSV
					ON		PSV.[mapJobsID]		=	P.[mapJobsID]
					AND		PSV.[PersonsID] 	=	P.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR



/*************************************************************************
	 STD Flag
*************************************************************************/
SET @varLogMsg = 'Update STD Flag & Coverage Begin Date'

UPDATE		DO
SET			[STDFlag]	=	'ADD'
FROM		DataOutSDCCC06Detail DO
				INNER JOIN	Persons50	P
					ON		P.[mapJobsID]		=	DO.[mapJobsID]
					AND		P.[PersonsID] 		=	DO.[PersonsID]
				INNER JOIN PersonCoverage50 AS PC
					ON 		PC.[mapJobsID] 		= P.[mapJobsID] 
					AND		PC.[EmployersID] 	= P.[EmployersID]
					AND 	PC.[PersonsID] 		= P.[PersonsID]
				INNER JOIN camProducts AS PROD
					ON  	PROD.[EmployersID] 	= PC.[EmployersID]
					AND 	PROD.[ProductsID] 	= PC.[ProductsID]
					AND		PROD.[EmployerKey]	IN ('5', '68')
				INNER JOIN camOptions AS OPT
					ON  	OPT.[EmployersID] 	= PC.[EmployersID]
					AND 	OPT.[ProductsID] 	= PC.[ProductsID]
					AND 	OPT.[OptionsID] 	= PC.[OptionsID]
					AND		OPT.[OptOutFlag]	= 0	
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
									

/*************************************************************************
	 STD Class 1
*************************************************************************/
SET @varLogMsg = 'Update STD Class = 1'

UPDATE		DO
SET			[STDClass]	=	'1'
FROM		DataOutSDCCC06Detail DO
				INNER JOIN	Persons50	P
					ON		P.[mapJobsID]		=	DO.[mapJobsID]
					AND		P.[PersonsID] 		=	DO.[PersonsID]
				INNER JOIN PersonCoverage50 AS PC
					ON 		PC.[mapJobsID] 		= P.[mapJobsID] 
					AND		PC.[EmployersID] 	= P.[EmployersID]
					AND 	PC.[PersonsID] 		= P.[PersonsID]
				INNER JOIN camProducts AS PROD
					ON  	PROD.[EmployersID] 	= PC.[EmployersID]
					AND 	PROD.[ProductsID] 	= PC.[ProductsID]
					AND		PROD.[EmployerKey]	= '5'
				INNER JOIN camOptions AS OPT
					ON  	OPT.[EmployersID] 	= PC.[EmployersID]
					AND 	OPT.[ProductsID] 	= PC.[ProductsID]
					AND 	OPT.[OptionsID] 	= PC.[OptionsID]
					AND		OPT.[OptOutFlag]	= 0	
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
									

/*************************************************************************
	 STD Class 2
*************************************************************************/
SET @varLogMsg = 'Update STD Class = 2'

UPDATE		DO
SET			[STDClass]	=	'2'
FROM		DataOutSDCCC06Detail DO
				INNER JOIN	Persons50	P
					ON		P.[mapJobsID]		=	DO.[mapJobsID]
					AND		P.[PersonsID] 		=	DO.[PersonsID]
				INNER JOIN PersonCoverage50 AS PC
					ON 		PC.[mapJobsID] 		= P.[mapJobsID] 
					AND		PC.[EmployersID] 	= P.[EmployersID]
					AND 	PC.[PersonsID] 		= P.[PersonsID]
				INNER JOIN camProducts AS PROD
					ON  	PROD.[EmployersID] 	= PC.[EmployersID]
					AND 	PROD.[ProductsID] 	= PC.[ProductsID]
					AND		PROD.[EmployerKey]	= '68'
				INNER JOIN camOptions AS OPT
					ON  	OPT.[EmployersID] 	= PC.[EmployersID]
					AND 	OPT.[ProductsID] 	= PC.[ProductsID]
					AND 	OPT.[OptionsID] 	= PC.[OptionsID]
					AND		OPT.[OptOutFlag]	= 0	
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	

/*************************************************************************
	 STD Effective Date
*************************************************************************/
SET @varLogMsg = 'Update STD Effective Date'

UPDATE		DO
SET			[STDEffectiveDate]	=	PC.[CoverageBeginDate]
FROM		DataOutSDCCC06Detail DO
				INNER JOIN	Persons50	P
					ON		P.[mapJobsID]		=	DO.[mapJobsID]
					AND		P.[PersonsID] 		=	DO.[PersonsID]
				INNER JOIN PersonCoverage50 AS PC
					ON 		PC.[mapJobsID] 		= P.[mapJobsID] 
					AND		PC.[EmployersID] 	= P.[EmployersID]
					AND 	PC.[PersonsID] 		= P.[PersonsID]
				INNER JOIN camProducts AS PROD
					ON  	PROD.[EmployersID] 	= PC.[EmployersID]
					AND 	PROD.[ProductsID] 	= PC.[ProductsID]
					AND		PROD.[EmployerKey]	in  ('5','68')
				INNER JOIN camOptions AS OPT
					ON  	OPT.[EmployersID] 	= PC.[EmployersID]
					AND 	OPT.[ProductsID] 	= PC.[ProductsID]
					AND 	OPT.[OptionsID] 	= PC.[OptionsID]
					AND		OPT.[OptOutFlag]	= 0	
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	

/*************************************************************************
	 LTD Flag
*************************************************************************/
SET @varLogMsg = 'Update LTD Flag'

UPDATE		DO
SET			[LTDFlag]	=	'ZZZ'
FROM		DataOutSDCCC06Detail DO
				INNER JOIN	Persons50	P
					ON		P.[mapJobsID]		=	DO.[mapJobsID]
					AND		P.[PersonsID] 		=	DO.[PersonsID]
				INNER JOIN PersonCoverage50 AS PC
					ON 		PC.[mapJobsID] 		= P.[mapJobsID] 
					AND		PC.[EmployersID] 	= P.[EmployersID]
					AND 	PC.[PersonsID] 		= P.[PersonsID]
				INNER JOIN camProducts AS PROD
					ON  	PROD.[EmployersID] 	= PC.[EmployersID]
					AND 	PROD.[ProductsID] 	= PC.[ProductsID]
					AND		PROD.[EmployerKey]	IN ('6', '68')
				INNER JOIN camOptions AS OPT
					ON  	OPT.[EmployersID] 	= PC.[EmployersID]
					AND 	OPT.[ProductsID] 	= PC.[ProductsID]
					AND 	OPT.[OptionsID] 	= PC.[OptionsID]
					AND		OPT.[OptOutFlag]	= 0	
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
	
/*************************************************************************
	 LTD Class 1
*************************************************************************/
SET @varLogMsg = 'Update LTD Class = 1'

UPDATE		DO
SET			[LTDClass]	=	'1'
FROM		DataOutSDCCC06Detail DO
				INNER JOIN	Persons50	P
					ON		P.[mapJobsID]		=	DO.[mapJobsID]
					AND		P.[PersonsID] 		=	DO.[PersonsID]
				INNER JOIN PersonCoverage50 AS PC
					ON 		PC.[mapJobsID] 		= P.[mapJobsID] 
					AND		PC.[EmployersID] 	= P.[EmployersID]
					AND 	PC.[PersonsID] 		= P.[PersonsID]
				INNER JOIN camProducts AS PROD
					ON  	PROD.[EmployersID] 	= PC.[EmployersID]
					AND 	PROD.[ProductsID] 	= PC.[ProductsID]
					AND		PROD.[EmployerKey]	= '6'
				INNER JOIN camOptions AS OPT
					ON  	OPT.[EmployersID] 	= PC.[EmployersID]
					AND 	OPT.[ProductsID] 	= PC.[ProductsID]
					AND 	OPT.[OptionsID] 	= PC.[OptionsID]
					AND		OPT.[OptOutFlag]	= 0	
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
									

/*************************************************************************
	 LTD Class 2
*************************************************************************/
SET @varLogMsg = 'Update LTD Class = 2'

UPDATE		DO
SET			[LTDClass]	=	'2'
FROM		DataOutSDCCC06Detail DO
				INNER JOIN	Persons50	P
					ON		P.[mapJobsID]		=	DO.[mapJobsID]
					AND		P.[PersonsID] 		=	DO.[PersonsID]
				INNER JOIN PersonCoverage50 AS PC
					ON 		PC.[mapJobsID] 		= P.[mapJobsID] 
					AND		PC.[EmployersID] 	= P.[EmployersID]
					AND 	PC.[PersonsID] 		= P.[PersonsID]
				INNER JOIN camProducts AS PROD
					ON  	PROD.[EmployersID] 	= PC.[EmployersID]
					AND 	PROD.[ProductsID] 	= PC.[ProductsID]
					AND		PROD.[EmployerKey]	= '68'
				INNER JOIN camOptions AS OPT
					ON  	OPT.[EmployersID] 	= PC.[EmployersID]
					AND 	OPT.[ProductsID] 	= PC.[ProductsID]
					AND 	OPT.[OptionsID] 	= PC.[OptionsID]
					AND		OPT.[OptOutFlag]	= 0	
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
	
/*************************************************************************
	 LTD Effective Date
*************************************************************************/
SET @varLogMsg = 'Update LTD Effective Date'

UPDATE		DO
SET			[LTDEffectiveDate]	=	PC.[CoverageBeginDate]
FROM		DataOutSDCCC06Detail DO
				INNER JOIN	Persons50	P
					ON		P.[mapJobsID]		=	DO.[mapJobsID]
					AND		P.[PersonsID] 		=	DO.[PersonsID]
				INNER JOIN PersonCoverage50 AS PC
					ON 		PC.[mapJobsID] 		= P.[mapJobsID] 
					AND		PC.[EmployersID] 	= P.[EmployersID]
					AND 	PC.[PersonsID] 		= P.[PersonsID]
				INNER JOIN camProducts AS PROD
					ON  	PROD.[EmployersID] 	= PC.[EmployersID]
					AND 	PROD.[ProductsID] 	= PC.[ProductsID]
					AND		PROD.[EmployerKey]	in  ('6','68')
				INNER JOIN camOptions AS OPT
					ON  	OPT.[EmployersID] 	= PC.[EmployersID]
					AND 	OPT.[ProductsID] 	= PC.[ProductsID]
					AND 	OPT.[OptionsID] 	= PC.[OptionsID]
					AND		OPT.[OptOutFlag]	= 0	
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
			
/*************************************************************************
BUSINESS RULE
*************************************************************************/

SET @varLogMsg = 'Business Rules'

EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutSDCCC06Detail', 'HomeZip', '-', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutSDCCC06Detail', 'SSN', '-', '', 0

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSDCCC06Detail', 'DeceasedDate',			112, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSDCCC06Detail', 'HireDate',				112, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSDCCC06Detail', 'TerminationDate',			112, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSDCCC06Detail', 'DateOfBirth',				112, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSDCCC06Detail', 'STDEffectiveDate',		112, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSDCCC06Detail', 'STDApplicationDate',		112, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSDCCC06Detail', 'LTDEffectiveDate',		112, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSDCCC06Detail', 'LTDApplicationDate',		112, 	0




IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/***********************************************************
	Add delimiter to last field
***********************************************************/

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
		/*
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutActivisionC09ADPFSAED',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'HealthCareIneligibleDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '19',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 999


		*/
		/**********************************************************************************************	
				Send Terms Once
		**********************************************************************************************/
		SET @varLogMsg = 'Send Terms Once'
	
		UPDATE	DO
		SET		[ErrorFlag] = '1'
		FROM	DataOutSDCCC06Detail DO
				INNER JOIN ArchiveDataOutSDCCC06Detail ADO
					ON		ADO.[mapJobsID]		=		DO.[mapJobsID]
					AND		ADO.[PersonsID]		=		DO.[PersonsID]
		WHERE	DO.[mapJobsID]		= @intJobsID
		AND		DO.[ActionFlag] 	= 'T'
		AND		ADO.[ActionFlag] 	= 'T'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				
		



		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END
		
		SET @varLogMsg = 'Track Changes Logic'

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

	END
	
/*************************************************************************
	Update Demographic information for Terms added back
*************************************************************************/
SET @varLogMsg = 'Update Demographic information for Terms added back'

UPDATE	DO
SET		[LastName] 		= P.[LastName],
		[FirstName] 	= P.[FirstName],
		[MiddleName] 	= P.[MiddleName],
		[AddressLine1] 	= P.[Address],
		[AddressLine2] 	= P.[Address2],
		[HomeCity]	   	= P.[City],
		[HomeState]		= P.[State],
		[HomeZip]		= P.[Zip],
		[DateOfBirth]	= P.[DateOfBirth],
		[WorkHours]		= P.[HoursWorkedPerWeek]
FROM	DataOutSDCCC06Detail DO
				INNER JOIN	Persons50	P
					ON		P.[mapJobsID]		=	DO.[mapJobsID]
					AND		P.[PersonsID] 		=	DO.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] = 'T'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


/*************************************************************************
	Date Formatting for Terms added back (if needed)
*************************************************************************/
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSDCCC06Detail', 'DateOfBirth',	112, 	0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutSDCCC06Detail', 'HomeZip', '-', '', 0

SET @varLogMsg = 'Term add-back Formatting'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Term add-back Formatting'


/*************************************************************************
HEADER / TRAILER
*************************************************************************/
SET @varLogMsg = 'Header - Delete Old record'

DELETE
FROM 	DataOutSDCCC06Header 
WHERE	[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	

SET @varLogMsg = 'Header - Insert Header record'

INSERT INTO DataOutSDCCC06Header
(
	mapEmployersID,
	mapJobsID,
	mapFileLoadLogID,
	RecordType,
	TransactionSet,
	TransactionDate,
	GroupID,
	GroupName,
	EntityID,
	EntityName,
	ContactCode,
	TechnicalContactName,
	TechnicalContactPhone,
	ErrorFlag,
	ActionFlag
)
(
SELECT
	@intEmployersID, 	 						--mapEmployersID
	@intJobsID,									--mapJobsID
	@intLogLoadID,								--mapFileLoadLogID
	'H', 				 						--RecordType
	'00',										--TransactionSet
	getdate(),									--TransactionDate
	'10102641',									--GroupID
	'Clay County School Districts',				--GroupName
	'36',										--EntityID
	'UnumProvident Benefit Administration',		--EntityName
	'EP',										--ContactCode
	'Feliccia West-Moore',						--TechnicalContactName
	'423-294-6000*',							--TechnicalContactPhone
	NULL,										--ErrorFlag
	NULL										--ActionFlag
)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


/*************************************************************************
	Format Header Date(s)
*************************************************************************/
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSDCCC06Header', 'TransactionDate',	112, 	0	

	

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

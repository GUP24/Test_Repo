CREATE PROCEDURE stage.sp_JobLogic_JSL_DalTile_C02_Hartford_EOI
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
Purpose :	This Proc will run Job specific logic for the Proprietary data feed from **Employer** to **Carrier**

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Anthony Bowman		09/28/2008

History:	Richard W Collins	10/23/2008
			Changed to use persons & personcoverage 66

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= xx
SET		@intJobsID 			= xxx
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_JSL_DalTile_C02_Hartford_EOI]	@intEmployersID, 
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

	SET 	@intEmployersID		= xx
	SET		@intJobsID 			= xxx
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_JSL_DalTile_C02_Hartford_EOI'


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

SET @varLogMsg = 'Update BASE Annual Earnings'

UPDATE	DO
SET		[BaseAnnualEarnings]	=	PSV.[Salary1Value]
FROM	DataOutDalTileC02Hartford DO
		INNER JOIN Persons66 AS P					      ON P.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN PersonSalaryValue50 AS PSV        	  ON PSV.[PersonsID]			=	P.[PersonsID]
														  AND PSV.[mapJobsID] 			= 	P.[mapJobsID]
                                                          AND PSV.[EmployersID] 		= 	P.[EmployersID]
		INNER JOIN PersonCoverage66 AS PC				  ON PC.[mapJobsID] 			= 	P.[mapJobsID]
														  AND PC.[EmployersID] 			= 	P.[EmployersID]
														  AND PC.[PersonsID] 			= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD					  ON PROD.[EmployersID] 		= 	PC.[EmployersID]
														  AND PROD.[ProductsID] 		= 	PC.[ProductsID]
		INNER JOIN camOptions AS OPT			          ON OPT.[EmployersID]			= 	PC.[EmployersID]
														  AND OPT.[ProductsID]			= 	PC.[ProductsID]
														  AND OPT.[OptionsID] 			= 	PC.[OptionsID]
																	
WHERE	DO.[mapJobsID]  = @intJobsID

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				

/*************************************************************************
Update EMPLOYEE Basic Life IN FORCE
*************************************************************************/
SET @varLogMsg = 'Update EMPLOYEE Basic Life IN FORCE'

UPDATE	DO
SET		[EmployeeBasicLifeInForce]	=	PC.[Volume]
FROM	DataOutDalTileC02Hartford DO
		INNER JOIN Persons66 AS P							ON P.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN PersonCoverage66 AS PC					ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
															AND	PC.[EmployersID] 			= 	P.[EmployersID]
															AND	PC.[PersonsID] 				= 	P.[PersonsID]
		INNER JOIN camOptions AS OPT						ON 	OPT.[EmployersID] 			= 	PC.[EmployersID]
															AND	OPT.[ProductsID]			= 	PC.[ProductsID]
															AND OPT.[OptionsID] 			= 	PC.[OptionsID]
															AND OPT.[EmployerKey]			=   10
		INNER JOIN camProducts AS PROD						ON 	PROD.[EmployersID] 			= 	PC.[EmployersID]
															AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
															AND PROD.[EmployerKey]			=	13
WHERE	DO.[mapJobsID]  = @intJobsID

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				

/*************************************************************************
Update EMPLOYEE Basic Life Total
*************************************************************************/
SET @varLogMsg = 'Update EMPLOYEE Basic Life Total'

UPDATE	DO
SET		[EmployeeBasicLifeTotal]	=	PC.[Volume]
FROM	DataOutDalTileC02Hartford DO
		INNER JOIN Persons66 AS P							ON P.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN PersonCoverage66 AS PC					ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
															AND	PC.[EmployersID] 			= 	P.[EmployersID]
															AND	PC.[PersonsID] 				= 	P.[PersonsID]
		INNER JOIN camOptions AS OPT						ON 	OPT.[EmployersID] 			= 	PC.[EmployersID]
															AND	OPT.[ProductsID]			= 	PC.[ProductsID]
															AND OPT.[OptionsID] 			= 	PC.[OptionsID]
															AND OPT.[EmployerKey]			=   10
		INNER JOIN camProducts AS PROD						ON 	PROD.[EmployersID] 			= 	PC.[EmployersID]
															AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
															AND PROD.[EmployerKey]			=	13
WHERE	DO.[mapJobsID]  = @intJobsID

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				

/*************************************************************************************
Update EmployeeSupplementalVoluntaryLifeInForce OPTIONID = 10
**************************************************************************************/
SET @varLogMsg = 'Update EMPLOYEE Supplemental-Voluntary Life INForce'

UPDATE	DO
SET		[EmployeeSupplementalVoluntaryLifeInForce]	=	PC.[Volume]
FROM	DataOutDalTileC02Hartford DO
		INNER JOIN Persons66 AS P							ON P.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN PersonCoverageCampus AS PC				ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
															AND	PC.[EmployersID] 			= 	P.[EmployersID]
															AND	PC.[PersonsID] 				= 	P.[PersonsID]
		INNER JOIN PendingPersCoverageCampus AS PPC			ON	PPC.[PersonsID]				=	P.[PersonsID]
															AND PPC.[mapJobsID] 			= 	P.[mapJobsID]
															AND	PPC.[EmployersID] 			= 	P.[EmployersID]
															AND PPC.eeElectionTypeID		!=	16
		INNER JOIN camOptions AS OPT						ON 	OPT.[EmployersID] 			= 	PC.[EmployersID]
															AND	OPT.[ProductsID]			= 	PC.[ProductsID]
															AND OPT.[OptionsID] 			= 	PC.[OptionsID]
															AND OPT.[OptOutFlag] 			= 	0
		INNER JOIN camProducts AS PROD						ON 	PROD.[EmployersID] 			= 	PC.[EmployersID]
															AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
															AND PROD.[EmployerKey]			=	14
WHERE	DO.[mapJobsID]  = @intJobsID

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				
			

/*************************************************************************************
Update EMPLOYEE Supplemental/Voluntary Life Additional Amount Requested OPTIONID = 99
**************************************************************************************/
SET @varLogMsg = 'Update EMPLOYEE Supplemental-Voluntary Life Additional Amount Requested'

UPDATE	DO
SET		[EmployeeSupplementalVoluntaryLifeAdditional]	=	PPC.[Volume]
FROM	DataOutDalTileC02Hartford DO
		INNER JOIN Persons66 AS P
															ON P.[PersonsID] = DO.[PersonsID]
		INNER JOIN PersonCoverageCampus AS PC				ON 	PC.[mapJobsID] 			= 	P.[mapJobsID]
															AND	PC.[EmployersID]		= 	P.[EmployersID]
															AND	PC.[PersonsID] 			= 	P.[PersonsID]
		INNER JOIN PendingPersCoverageCampus AS PPC			ON	PPC.[PersonsID]			=	P.[PersonsID]
															AND PPC.eeElectionTypeID		!=	16
		INNER JOIN camOptions AS OPT						ON 	OPT.[EmployersID] 		= 	PC.[EmployersID]
															AND	OPT.[ProductsID]		= 	PC.[ProductsID]
															AND OPT.[OptionsID]			= 	PC.[OptionsID]
															AND OPT.[EmployerKey] 		= 	99
		INNER JOIN camProducts AS PROD						ON 	PROD.[EmployersID] 		= 	PC.[EmployersID]
															AND	PROD.[ProductsID] 		= 	PC.[ProductsID]
															AND PROD.[EmployerKey]			=	14
WHERE	DO.[mapJobsID]  = @intJobsID

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				



/*************************************************************************************
Update EMPLOYEE Supplemental/Voluntary Life Total
**************************************************************************************/
SET @varLogMsg = 'Update EMPLOYEE Supplemental-Voluntary Life Total'

UPDATE	DO
SET		[EmployeeSupplementalVoluntaryLifeTotal]	=	PPC.[Volume]
FROM	DataOutDalTileC02Hartford DO
		INNER JOIN Persons66 AS P
															ON P.[PersonsID] = DO.[PersonsID]
		INNER JOIN PendingPersCoverageCampus AS PPC ON PPC.[PersonsID]					=	P.[PersonsID]
															AND PPC.[mapJobsID] 			= 	P.[mapJobsID]
															AND	PPC.[EmployersID] 			= 	P.[EmployersID]
															AND PPC.eeElectionTypeID		!=	16
		INNER JOIN camOptions AS OPT						ON 	OPT.[EmployersID] 			= 	PPC.[EmployersID]
															AND	OPT.[ProductsID]			= 	PPC.[ProductsID]
															AND OPT.[OptionsID] 			= 	PPC.[OptionsID]
															AND OPT.[EmployerKey] 			= 	10
		INNER JOIN camProducts AS PROD						ON 	PROD.[EmployersID] 			= 	PPC.[mapEmployersID]
															AND	PROD.[ProductsID] 			= 	PPC.[ProductsID]
															AND PROD.[EmployerKey]			=	14
WHERE	DO.[mapJobsID]  = @intJobsID

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				


/*************************************************************************************
Update EMPLOYEE Supplemental/Voluntary Life Additional Amount Requested OPTIONID = 10
**************************************************************************************/
SET @varLogMsg = 'Update EMPLOYEE Supplemental-Voluntary Life Additional Amount Requested'

UPDATE	DO
SET		[EmployeeSupplementalVoluntaryLifeAdditional]	=	CAST(DO.[EmployeeSupplementalVoluntaryLifeTotal] as decimal(18,2)) - CAST(DO.EmployeeSupplementalVoluntaryLifeInForce as decimal(18,2))
FROM	DataOutDalTileC02Hartford DO
WHERE DO.[mapJobsID] = @intJobsID

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				

/*************************************************************************************
Update Spouse SupplementalVoluntaryLifeInForce OPTIONID = 10
**************************************************************************************/
SET @varLogMsg = 'Update SPOUSE Supplemental-Voluntary Life INForce'

UPDATE	DO
SET		[SpouseSupplementalVoluntaryLifeInForce]	=	PC.[Volume]
FROM	DataOutDalTileC02Hartford DO
		INNER JOIN Persons66 AS P							ON P.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN PersonCoverageCampus AS PC				ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
															AND	PC.[EmployersID] 			= 	P.[EmployersID]
															AND	PC.[PersonsID] 				= 	P.[PersonsID]
		INNER JOIN PendingPersCoverageCampus AS PPC			ON	PPC.[PersonsID]				=	P.[PersonsID]
															AND PPC.[mapJobsID]				= 	P.[mapJobsID]
															AND	PPC.[EmployersID] 			= 	P.[EmployersID]
															AND PPC.eeElectionTypeID		!=	16
		INNER JOIN camOptions AS OPT						ON 	OPT.[EmployersID] 			= 	PC.[EmployersID]
															AND	OPT.[ProductsID]			= 	PC.[ProductsID]
															AND OPT.[OptionsID] 			= 	PC.[OptionsID]
															AND OPT.[OptOutFlag] 			= 	0
		INNER JOIN camProducts AS PROD						ON 	PROD.[EmployersID] 			= 	PC.[EmployersID]
															AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
															AND PROD.[EmployerKey]			=	16
WHERE	DO.[mapJobsID]  = @intJobsID

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	

/*************************************************************************************
Update SPOUSE Supplemental/Voluntary Life Total
**************************************************************************************/
SET @varLogMsg = 'Update SPOUSE Supplemental-Voluntary Life Total'

UPDATE	DO
SET		[SpouseSupplementalVoluntaryLifeTotal]	=	PPC.[Volume]
FROM	DataOutDalTileC02Hartford DO
		INNER JOIN Persons66 AS P							ON	P.[PersonsID]				=   DO.[PersonsID]
		INNER JOIN PendingPersCoverageCampus AS PPC			ON	PPC.[PersonsID]				=	P.[PersonsID]
															AND PPC.[mapJobsID] 			= 	P.[mapJobsID]
															AND	PPC.[EmployersID] 			= 	P.[EmployersID]
															--AND PPC.[ProductsID]			=	16
															AND PPC.eeElectionTypeID		!=	16
		INNER JOIN camOptions AS OPT						ON 	OPT.[EmployersID] 			= 	PPC.[EmployersID]
															AND	OPT.[ProductsID]			= 	PPC.[ProductsID]
															AND OPT.[OptionsID] 			= 	PPC.[OptionsID]
															AND OPT.[OptionsID] 			= 	PPC.[OptionsID]
															AND OPT.[EmployerKey] 			= 	10
		INNER JOIN camProducts AS PROD						ON 	PROD.[EmployersID] 			= 	PPC.[mapEmployersID]
															AND	PROD.[ProductsID] 			= 	PPC.[ProductsID]
															AND PROD.[EmployerKey]			=	16
WHERE	DO.[mapJobsID]  = @intJobsID

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				


/*************************************************************************************
Update SPOUSE Supplemental/Voluntary Life Additional Amount Requested OPTIONID = 99
**************************************************************************************/
SET @varLogMsg = 'Update SPOUSE Supplemental-Voluntary Life Additional Amount Requested'

UPDATE	DO
SET		[SpouseSupplementalVoluntaryLifeAdditional]	=	PPC.[Volume]
FROM	DataOutDalTileC02Hartford DO
		INNER JOIN Persons66 AS P							ON P.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN PersonCoverageCampus AS PC				ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
															AND	PC.[EmployersID] 			= 	P.[EmployersID]
															AND	PC.[PersonsID] 				= 	P.[PersonsID]
		INNER JOIN PendingPersCoverageCampus AS PPC			ON  PPC.[PersonsID]				=	P.[PersonsID]
															AND PPC.[mapJobsID]				= 	P.[mapJobsID]
															AND	PPC.[EmployersID] 			= 	P.[EmployersID]
															AND PPC.eeElectionTypeID		!=	16
		INNER JOIN camOptions AS OPT						ON 	OPT.[EmployersID] 			= 	PPC.[EmployersID]
															AND	OPT.[ProductsID]			= 	PPC.[ProductsID]
															AND OPT.[OptionsID] 			= 	PPC.[OptionsID]
															AND OPT.[EmployerKey] 			= 	99
		INNER JOIN camProducts AS PROD						ON 	PROD.[EmployersID] 			= 	PC.[EmployersID]
															AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
															AND PROD.[EmployerKey]			=	16
WHERE	DO.[mapJobsID]  = @intJobsID

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				

/*************************************************************************************
Update SPOUSE Supplemental/Voluntary Life Additional Amount Requested OPTIONID = 10
**************************************************************************************/
SET @varLogMsg = 'Update SPOUSE Supplemental-Voluntary Life Additional Amount Requested'

UPDATE	DO
SET		[SpouseSupplementalVoluntaryLifeAdditional]	=	CAST(DO.[SpouseSupplementalVoluntaryLifeTotal] as decimal(18,2)) - CAST(DO.SpouseSupplementalVoluntaryLifeInForce as decimal(18,2))
FROM	DataOutDalTileC02Hartford DO
		INNER JOIN Persons66 AS P							ON P.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN PersonCoverageCampus AS PC				ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
															AND	PC.[EmployersID] 			= 	P.[EmployersID]
															AND	PC.[PersonsID] 				= 	P.[PersonsID]
		INNER JOIN PendingPersCoverageCampus AS PPC			ON  PPC.[PersonsID]				=	P.[PersonsID]
															AND PPC.[mapJobsID]				= 	P.[mapJobsID]
															AND	PPC.[EmployersID] 			= 	P.[EmployersID]
															AND PPC.eeElectionTypeID		!=	16
		INNER JOIN camOptions AS OPT						ON 	OPT.[EmployersID] 			= 	PPC.[EmployersID]
															AND	OPT.[ProductsID]			= 	PPC.[ProductsID]
															AND OPT.[OptionsID] 			= 	PPC.[OptionsID]
															AND OPT.[OptOutFlag] 			= 	0
		INNER JOIN camProducts AS PROD						ON 	PROD.[EmployersID] 			= 	PC.[EmployersID]
															AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
															AND PROD.[EmployerKey]			=	16
WHERE	DO.[mapJobsID]  = @intJobsID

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
BUSINESS RULE
*************************************************************************/

SET @varLogMsg = 'Business Rules'

EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutDalTileC02Hartford', 'EmployeeSSN', '-', '', 0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutDalTileC02Hartford', 'DateofHire',	996,	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutDalTileC02Hartford', 'EmployeeDateofBirth',	996, 	0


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
--		DECLARE	@varValue	varchar(255)
--		SET		@varValue = CAST(GETDATE() as varchar)
--		
--		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
--									@intJobsID 				= @intJobsID,
--									@varTableName			= 'DataOutActivisionC09ADPFSAED',
--									@varActionFlag			= 'T',
--									@varDOFieldName			= 'HealthCareIneligibleDate',
--									@intCoverageDate		= 1,
--									@varCampusVersionTable	= '50',
--									@varDateMinus1Day		= 'CoverageBeginDate',
--									@varProductEmployerKey	= '19',
--									@varDateForNulls		= @varValue,
--									@intConvertDateFormat	= 999


		/**********************************************************************************************	
				Update Demographic Information from Campus for Records added back
				from the Archive data table.
		**********************************************************************************************/
		
		/*
		
		
		UPDATE	DO
		SET		[LastName] = P.[LastName],
				[FirstName] = P.[FirstName]
				.
				.
				.
		FROM	DataOutXXX DO
				INNER JOIN Persons P
					ON P.[mapJobsID] = DO.[mapJobsID]
					ON P.[PersonsID] = DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		
		
		
		*/
		
		
		/**********************************************************************************************	
				Do not send term
		**********************************************************************************************/
			
		/*
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOUTxxx',
									@vcColumnName	= 'Fieldxxx',
									@intTimeOrDays	= 0
		*/
		
		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END
		
		SET @varLogMsg = 'Track Changes Logic'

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
	 HEADER / TRAILER
*************************************************************************/
/*
SET @varLogMsg = 'HEADER / TRAILER'	



IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
		END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

*/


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

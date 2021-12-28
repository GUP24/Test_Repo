CREATE PROCEDURE [stage].[sp_JobLogic_VWB_PayCycle]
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
Purpose :	This Proc will run Job specific logic for the VWB PayCycle Change
			data feed Campus to VWB

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		04/10/2007	

History:	Richard W Collins		04/20/2007	TD#2277 (BAEDI) and ITG #52315
			Added coding to include Location Changes
			
			Anthony Bowman			05/15/2008	TD#2996 Precept - Crane P02 payroll Update File
			Added coding to only send Termed records 1 time.
			
			Anthony Bowman			08/26/2008	TD#2482 - JSL - CCB P02 VWB Outbound Feed
			Update EffectiveDateofChange to date of file creation.
			
			Bobby Viall				02/15/2009	TD#3765 (BAEDI)
			Updated coding for sp_br_PayCycle Registry Key 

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


EXEC 	[dbo].[sp_JobLogic_VWB_PayCycle]	@intEmployersID, 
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
DECLARE @varPayCycleRegistryKey	varchar(50)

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

SET @varStoredProc = 'sp_JobLogic_VWB_PayCycle'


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

-- Update BAFF Class ID

SET @varLogMsg = 'Update BAFF Class ID'

UPDATE	DO
SET		[BAFFClassID]	=	CL.[EmployerKey]
FROM	DataOutVWBPayCycle DO
		INNER JOIN camClasses CL
			ON CL.[eeClassID] = DO.[eeClassID]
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

--EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAEI', 'SocialSecurity', '-', '', 0
--EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'BirthDate',					999, 	0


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
				Update Changed PayCycle Name in OldPayCycle field
		**********************************************************************************************/
		SET @varLogMsg = 'Update Changed PayCycle Name in OldPayCycle field'
		
		UPDATE	DO
		SET		[oldPayCycleName] = ADO.[newPayCycleName],
				[EffectiveDateofChange] = Convert(varchar,getdate(),101)
		FROM	DataOutVWBPayCycle DO
				INNER JOIN ArchiveDataOutVWBPayCycle ADO
					ON 		ADO.[mapJobsID] 	= 	DO.[mapJobsID]
					AND		ADO.[PersonsID]		=	DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'C'
		AND		DO.[PayCycleName] != ADO.[PayCycleName]
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				
			
		/**********************************************************************************************	
				Clear PayCycle Name in OldPayCycle, NewPayCycle fields
				for unchanged PayCycles
		**********************************************************************************************/
		SET @varLogMsg = 'Clear Payycle Name in OldPayCycle, NewPayCycle fields for unchanged PayCycles'
		
		UPDATE	DO
		SET		[oldPayCycleName] = NULL,
				[newPayCycleName] = NULL
		FROM	DataOutVWBPayCycle DO
				INNER JOIN ArchiveDataOutVWBPayCycle ADO
					ON 		ADO.[mapJobsID] 	= 	DO.[mapJobsID]
					AND		ADO.[PersonsID]		=	DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'C'
		AND		ISNULL(DO.[PayCycleName],'') = ISNULL(ADO.[PayCycleName],'')
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				
		
		/**********************************************************************************************	
				Update Changed Location Name in oldLocationName field
		**********************************************************************************************/
		SET @varLogMsg = 'Update Changed Location Name in oldLocationName field'
		
		UPDATE	DO
		SET		[oldLocationName] = ADO.[newLocationName],
				[EffectiveDateofChange] = Convert(varchar,getdate(),101)
		FROM	DataOutVWBPayCycle DO
				INNER JOIN ArchiveDataOutVWBPayCycle ADO
					ON 		ADO.[mapJobsID] 	= 	DO.[mapJobsID]
					AND		ADO.[PersonsID]		=	DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'C'
		AND		DO.[LocationName] != ADO.[LocationName]
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				
		
		
		/**********************************************************************************************	
				Clear Location Name in OldPayCycle, NewPayCycle fields
				for unchanged PayCycles
				
				-- Removed per ISD version 2007.04
		**********************************************************************************************/
		/*
		SET @varLogMsg = 'Clear Location Name in OldPayCycle, NewPayCycle fields for unchanged PayCycles'
		
		UPDATE	DO
		SET		[oldLocationName] = NULL,
				[newLocationName] = NULL
		FROM	DataOutVWBPayCycle DO
				INNER JOIN ArchiveDataOutVWBPayCycle ADO
					ON 		ADO.[mapJobsID] 	= 	DO.[mapJobsID]
					AND		ADO.[PersonsID]		=	DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'C'
		AND		ISNULL(DO.[LocationName],'') = ISNULL(ADO.[LocationName],'')
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				
			
		*/
		
		/**********************************************************************************************	
				Update HomeAddress field if Address changed
		**********************************************************************************************/
		SET @varLogMsg = 'Update HomeAddress field if Address changed'

		UPDATE	DO
		SET		[HomeAddress] = DO.[Address],
				[EffectiveDateofChange] = Convert(varchar,getdate(),101)
		FROM	DataOutVWBPayCycle DO
				INNER JOIN ArchiveDataOutVWBPayCycle ADO
					ON 		ADO.[mapJobsID] 	= 	DO.[mapJobsID]
					AND		ADO.[PersonsID]		=	DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'C'
		AND		ISNULL(DO.[Address],'') != ISNULL(ADO.[Address],'')
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				
			

		/**********************************************************************************************	
				Update HomeAddress2 field if Address2 changed
		**********************************************************************************************/
		SET @varLogMsg = 'Update HomeAddress2 field if Address2 changed'

		UPDATE	DO
		SET		[HomeAddress2] = DO.[Address2],
				[EffectiveDateofChange] = Convert(varchar,getdate(),101)
		FROM	DataOutVWBPayCycle DO
				INNER JOIN ArchiveDataOutVWBPayCycle ADO
					ON 		ADO.[mapJobsID] 	= 	DO.[mapJobsID]
					AND		ADO.[PersonsID]		=	DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'C'
		AND		ISNULL(DO.[Address2],'') != ISNULL(ADO.[Address2],'')
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				
			
		/**********************************************************************************************	
				Update HomeCity field if City changed
		**********************************************************************************************/
		SET @varLogMsg = 'Update HomeCity field if City changed'

		UPDATE	DO
		SET		[HomeCity] = DO.[City],
				[EffectiveDateofChange] = Convert(varchar,getdate(),101)
		FROM	DataOutVWBPayCycle DO
				INNER JOIN ArchiveDataOutVWBPayCycle ADO
					ON 		ADO.[mapJobsID] 	= 	DO.[mapJobsID]
					AND		ADO.[PersonsID]		=	DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'C'
		AND		ISNULL(DO.[City],'') != ISNULL(ADO.[City],'')
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				

		/**********************************************************************************************	
				Update HomeState field if State changed
		**********************************************************************************************/
		SET @varLogMsg = 'Update HomeState field if State changed'

		UPDATE	DO
		SET		[HomeState] = DO.[State],
				[EffectiveDateofChange] = Convert(varchar,getdate(),101)
		FROM	DataOutVWBPayCycle DO
				INNER JOIN ArchiveDataOutVWBPayCycle ADO
					ON 		ADO.[mapJobsID] 	= 	DO.[mapJobsID]
					AND		ADO.[PersonsID]		=	DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'C'
		AND		ISNULL(DO.[State],'') != ISNULL(ADO.[State],'')
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				
			
		/**********************************************************************************************	
				Update HomeZip field if Zip changed
		**********************************************************************************************/
		SET @varLogMsg = 'Update HomeZip field if Zip changed'

		UPDATE	DO
		SET		[HomeZip] = DO.[Zip],
				[EffectiveDateofChange] = Convert(varchar,getdate(),101)
		FROM	DataOutVWBPayCycle DO
				INNER JOIN ArchiveDataOutVWBPayCycle ADO
					ON 		ADO.[mapJobsID] 	= 	DO.[mapJobsID]
					AND		ADO.[PersonsID]		=	DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'C'
		AND		ISNULL(DO.[Zip],'') != ISNULL(ADO.[Zip],'')
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				


		/**********************************************************************************************	
				Update Changed Last Name in OldLastName field
		**********************************************************************************************/
		SET @varLogMsg = 'Update Changed Last Name in OldLastName field'
		
		UPDATE	DO
		SET		[oldName] = ADO.[LastName],
				[EffectiveDateofChange] = Convert(varchar,getdate(),101)
		FROM	DataOutVWBPayCycle DO
				INNER JOIN ArchiveDataOutVWBPayCycle ADO
					ON 		ADO.[mapJobsID] 	= 	DO.[mapJobsID]
					AND		ADO.[PersonsID]		=	DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'C'
		AND		DO.[LastName] != ADO.[LastName]
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR				
			
		
			
		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END
		
		SET @varLogMsg = 'Track Changes Logic'

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
		

/*************************************************************************
	Anthony - TD #2482 - Update EffectiveDateofChange
*************************************************************************/
		SET @varLogMsg = 'Update EffectiveDateofChange on TrackChanges'
		
		UPDATE 		DO
		SET			[EffectiveDateofChange] = Convert(varchar,getdate(),101)
		FROM DataOutVWBPayCycle AS DO
		WHERE DO.[ActionFlag] is not null

		
/*************************************************************************
	Anthony - TD #2996 - Update EmploymentStatus
*************************************************************************/
		SET @varLogMsg = 'Update EmploymentStatus on TrackChanges'
		
		UPDATE 		DO
		SET			[EmploymentStatus] 	= 'Terminated'
		FROM DataOutVWBPayCycle AS DO
		WHERE DO.[ActionFlag] = 'T'
		
		
		

/*************************************************************************
	Anthony - TD #2996 - Do not send term records more than 1 time
*************************************************************************/

		SET @varLogMsg = 'Error #1 - Do not send term records more than once'
				
		UPDATE      DO
        SET         [ErrorFlag]       =     1
        FROM  DataOutVWBPayCycle AS DO Inner Join ArchiveDataOutVWBPayCycle AS ADO                
                          ON    ADO.[mapJobsID]               =     DO.[mapJobsID]
                          AND   ADO.[PersonsID]               =     DO.[PersonsID]
                          AND   ADO.[ActionFlag]              =     'T'
        WHERE DO.[mapJobsID] = @intJobsID
        AND         DO.[ActionFlag] = 'T'
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
	END
	

/***************************************************************************************
	Use the Job Registry Key sp_br_PayCycle to look up Stored Proc for P02 Update.
****************************************************************************************/
		SET @varLogMsg = 'Exec sp_br_PayCycle'
		EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'sp_br_PayCycle', @varPayCycleRegistryKey OUTPUT


		IF 	ISNULL(@varPayCycleRegistryKey,' ') != ' '
			BEGIN
				EXEC @varPayCycleRegistryKey	@intJobsID, @intEmployersID, @intLogLoadID

				--EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Run ClayCounty_PO2 update'
				EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varPayCycleRegistryKey, @varLogMsg, 1, -1, @@ERROR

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
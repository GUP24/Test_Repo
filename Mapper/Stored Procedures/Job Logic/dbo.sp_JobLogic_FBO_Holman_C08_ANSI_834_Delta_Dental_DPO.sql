create procedure stage.sp_JobLogic_FBO_Holman_C08_ANSI_834_Delta_Dental_DPO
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
Purpose :	This Proc will run Job specific logic for the 834 data feed from FBO-Holman to Delta Dental

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Gopala		05/25/2006

History:	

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


EXEC 	[dbo].[sp_JobLogic_FBO_Holman_C08_ANSI_834_Delta_Dental_DPO]	@intEmployersID, 
													@intJobsID,
													@intLogLoadID,
													@intTestMode,
													@intAuditMode,
													@intTrackChanges
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE	@numIsaRecordID			numeric
DECLARE	@numGsRecordID			numeric
DECLARE	@numStRecordID			numeric
DECLARE	@num1000C				numeric

DECLARE	@varIsaID				varchar(15)
DECLARE	@varGsID				varchar(15)
DECLARE	@varStID				varchar(15)

DECLARE	@varBGN08				varchar(2)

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

SET @varStoredProc = 'sp_JobLogic_FBO_Holman_C08_ANSI_834_Delta_Dental_DPO'

EXEC sp_834_GetInterchangeCtrlNumber 	@intEmployersID, 
					@intJobsID, 
					@varIsaID OUTPUT       
SET	@varGsID = '1'
SET	@varStID = '0001'

IF	@intAuditMode IS NULL
	BEGIN
		SET @intError = 2
		GOTO ERRORHANDLER
	END

SET	@varBGN08 = ''
IF	@intAuditMode = 1
	SET	@varBGN08 = '4'
ELSE
	IF @intAuditMode = 0
		SET @varBGN08 = '2'
		
		

/*******************************
		ISA
*******************************/
EXEC @numIsaRecordID = sp_834_InsertISA	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
										@varISA01 = '00', 
										@varISA02 = '', 
										@varISA03 = '00', 
										@varISA04 = '', 
										@varISA05 = 'ZZ', 
										@varISA06 = '01-0278678', 
										@varISA07 = 'ZZ', 
										@varISA08 = '942411167', 
										@varISA11 = 'U', 
										@varISA12 = '00401', 
										@varISA13 = @varIsaID, 
										@varISA14 = '0', 
										@varISA16 = ':'

/************************
	GS
************************/
EXEC @numGsRecordID = sp_834_InsertGS	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
										@varGS01 = 'BE', 
										@varGS02 = '01-0278678', 
										@varGS03 = '942411167', 
										@varGS06 = @varGsID, 
										@varGS07 = 'X', 
										@varGS08 = '004010X095A1', 
										@numIsaRecordID = @numIsaRecordID, 
										@numParentRecordID = @numIsaRecordID

/***********************
	ST
***********************/
EXEC @numStRecordID = sp_834_InsertST	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
										@varST02 = @varStID, 
										@numIsaRecordID = @numIsaRecordID, 
										@numGsRecordID = @numGsRecordID, 
										@numParentRecordID = @numGsRecordID

/*********************
	BGN
*********************/
EXEC sp_834_InsertBGN					@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
										@varBGN01 = '00', 
										@varBGN08 = @varBGN08, 
										@intSendTimeCode = 1, 
										@numIsaRecordID = @numIsaRecordID, 
										@numGsRecordID = @numGsRecordID, 
										@numStRecordID = @numStRecordID, 
										@numParentRecordID = @numStRecordID

SET @varLogMsg = '834 Header Mapping'			

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg		

/*********************
	BGN
*********************/
EXEC sp_834_InsertREF_TransactionSetPolicyNumber	@intEmployersID, @intJobsID, 
													@intLogLoadID, @intTestMode, 
													@varREF02 = 'FL0157100001', 
													@numIsaRecordID = @numIsaRecordID, 
													@numGsRecordID = @numGsRecordID, 
													@numStRecordID = @numStRecordID, 
													@numParentRecordID = @numStRecordID						


SET @varLogMsg = '834 Transaction Set Policy'	
							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg								

							
/******************
	DTP - File Effective Date
******************/
DECLARE @varCurrentDate DateTime
SET @varCurrentDate = CONVERT(varchar, GETDATE(), 112)

EXEC sp_834_InsertDTP_FileEffectiveDate		@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,
											@varDTP01			= '007',
											@varDTP03			= @varCurrentDate,
											@numIsaRecordID 	= @numIsaRecordID, 
											@numGsRecordID 		= @numGsRecordID, 
											@numStRecordID 		= @numStRecordID, 
											@numParentRecordID 	= @numStRecordID
						

SET @varLogMsg = '834 File Effective Date'
						
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 	@varLogMsg							


/*******************
	1000 A - Sponsor Name
*******************/
EXEC sp_834_InsertN1_1000A_SponsorName	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
										'P5', 			--@varN101, 
										'HOLMAN', 		--@varN102, 
										'ZZ', 			--@varN103, 
										'210610247', 	--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

										
/*******************
	1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
										'IN', 			--@varN101, 
										'DELTA DENTAL INSURANCE COMPANY',		--@varN102, 
										'FI',			--@varN103, 
										'942411167',	--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

/*******************
	1000 C - TPA / Broker Name
*******************/
EXEC @num1000C = sp_834_InsertN1_1000C_TPABrokerName	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
														'TV',					--@varN101, 
														'UNUMPROVIDENT CAMPUS',	--@varN102, 
														'FI',					--@varN103, 
														'010278678',			--@varN104, 
														@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

										
SET @varLogMsg = '834 Loop 1000 Mapping'	

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg 						

/************************************************
	***************************************
		Insert the Dynamic Mapping Group 1
	***************************************
************************************************/
EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1

SET @varLogMsg = 'Dynamic Mapping'
							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*************************************************************************
		834 Conversions
*************************************************************************/
EXEC sp_834_Conversion		@intJobsID


SET @varLogMsg = '834 Conversions for Job'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg



/*************************************************************************
	834 Field Conversions
*************************************************************************/

EXEC sp_834_FieldConversion	@intEmployersID, @intJobsID


SET @varLogMsg = '834 Field Conversions'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/************************
		There other change deals with the address logic.  
		It needs to be changed to: 
		If a dependent has a different address then the subscriber (employee), 
		then only pass the subscriber’s address.  
		Do not pass the different dependent address.
************************/
UPDATE	DOD
SET		N301_Address_Information = DOP.N301_Address_Information
FROM	DataOut834N3 AS DOP
		INNER JOIN DataOut834N3 AS DOD
			ON	DOD.PersonsMapperID = DOP.PersonsMapperID
			AND	DOD.IsSubscriber = 0
			AND	DOD.N301_Address_Information != DOP.N301_Address_Information
WHERE	DOP.mapjobsid = @intJobsID
AND		DOP.IsSubscriber = 1


UPDATE	DOD
SET		N401_City_Name = DOP.N401_City_Name
FROM	DataOut834N4 AS DOP
		INNER JOIN DataOut834N4 AS DOD
			ON	DOD.PersonsMapperID = DOP.PersonsMapperID
			AND	DOD.IsSubscriber = 0
			AND	ISNULL(DOD.N401_City_Name, '') 	!= 	ISNULL(DOP.N401_City_Name, '')
WHERE	DOP.mapjobsid = @intJobsID
AND		DOP.IsSubscriber = 1


UPDATE	DOD
SET		N402_State_Or_Prov_Code = DOP.N402_State_Or_Prov_Code
FROM	DataOut834N4 AS DOP
		INNER JOIN DataOut834N4 AS DOD
			ON	DOD.PersonsMapperID = DOP.PersonsMapperID
			AND	DOD.IsSubscriber = 0
			AND	ISNULL(DOD.N402_State_Or_Prov_Code, '') 	!= 	ISNULL(DOP.N402_State_Or_Prov_Code, '')
WHERE	DOP.mapjobsid = @intJobsID
AND		DOP.IsSubscriber = 1


UPDATE	DOD
SET		N403_Postal_Code = DOP.N403_Postal_Code
FROM	DataOut834N4 AS DOP
		INNER JOIN DataOut834N4 AS DOD
			ON	DOD.PersonsMapperID = DOP.PersonsMapperID
			AND	DOD.IsSubscriber = 0
			AND	ISNULL(DOD.N403_Postal_Code, '') 	!= 	ISNULL(DOP.N403_Postal_Code, '')
WHERE	DOP.mapjobsid = @intJobsID
AND		DOP.IsSubscriber = 1

SET @varLogMsg = 'Address logic'
							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


---------------------------------------------------------------------------------------
--  njohnson 4/14/2004
--  DTP 348 should always be the first day of the month on which the file is sent,
--  the only exception being if the CoverageBeginDate is after the first of the month.
---------------------------------------------------------------------------------------
DECLARE @FirstOfMonth VARCHAR(8)
SET @FirstOfMonth = LEFT(CONVERT(VARCHAR, GETDATE(), 112)  ,6) + '01'

UPDATE DO
SET DTP03_Date_Time_Period = CONVERT(VARCHAR, dbo.mapMaxDate(DTP03_Date_Time_Period, @FirstOfMonth), 112)
FROM DataOut834DTP DO
WHERE DO.mapJobsID = @intJobsID
AND DTP01_Date_Time_Qualifier = '348'

SET @varLogMsg = 'Update DTP date'
							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
	Pre track changes Job Logic  (normally all custom logic done HERE)
*************************************************************************/



SET @varLogMsg = '834 Pre Track Changes Job Logic'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg




/*************************************************************************
	834 Track Changes
*************************************************************************/
EXEC sp_TrackChanges_834_Standard	@intEmployersID, @intJobsID, @intTestMode, @intLogLoadID, @intAuditMode
					

SET @varLogMsg = '834 Track Changes'	

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg					



/*************************************************************************
	Post track changes Job Logic 
	(NOT STANDARD 834 Protocol!!!  DO NOT ADD CODE HERE UNLESS WE ARE DOING SPECIAL TC WORK)
*************************************************************************/

/*
SET @varLogMsg = '834 Pre Track Changes Job Logic'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg
*/


/************************
	SE
************************/
EXEC sp_834_InsertSE	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
			@varSE02 	= @varStID, 
			@numIsaRecordID = @numIsaRecordID, 
			@numGsRecordID 	= @numGsRecordID, 
			@numStRecordID 	= @numStRecordID, 
			@numParentRecordID = @numStRecordID--@numGsRecordID


/************************
	GE
************************/
EXEC sp_834_InsertGE	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
			@varGE02 	= @varGsID, 
			@numIsaRecordID = @numIsaRecordID, 
			@numGsRecordID 	= @numGsRecordID, 
			@numParentRecordID = @numGsRecordID--@numIsaRecordID


/************************
	IEA
************************/
EXEC sp_834_InsertIEA	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,
			@varIEA02 = @varIsaID,
			@numIsaRecordID = @numIsaRecordID


SET @varLogMsg = '834 Trailer Records'
		
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg	


/************************
Update the RecordID's (ParentRecordID)
************************/
EXEC sp_834_Update_Linked_RecordID	@intEmployersID, 
					@intJobsID, 
					8 --8 is the INS Loop


SET @varLogMsg = '834 Update Linked RecordIDs'
					
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg		

/************************
Update the Count for SE
************************/
					
EXEC sp_834_UpdateCountForSE		@intEmployersID, 
					@intJobsID
				
									
SET @varLogMsg = '834 Update Count for SE'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg	


/************************
		"we want the 348 date to be the first of the month that a change occurs, 
		and for the dependent, the 348 date would be the actual date"
		DTP03_Date_Time_Period
************************/
UPDATE	DODTPE
SET		[DTP03_Date_Time_Period] = LEFT(DODTPN.[DTP03_Date_Time_Period], 6) + '01'
FROM	DataOut834DTP AS DODTPN
		INNER JOIN DataOut834DTP AS DODTPE
			ON 	DODTPE.[mapJobsID] 					= 	DODTPN.[mapJobsID]
			AND DODTPE.[PersonsMapperID] 			= 	DODTPN.[PersonsMapperID]
			AND	DODTPE.[DTP01_Date_Time_Qualifier] 	= 	'348'
			AND	ISNULL(DODTPE.[ActionFlag], '') 	!= 	'N'
WHERE	DODTPN.[mapJobsID] = @intJobsID
AND		DODTPN.[IsSubscriber] = 0
AND		DODTPN.[DTP01_Date_Time_Qualifier] = '348'
AND		ISNULL(DODTPN.[ActionFlag], '') = 'N'


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 10 THEN 'Error There was a Problem with ' + @varLogMsg
			ELSE 'General Error at ' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0, 0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go

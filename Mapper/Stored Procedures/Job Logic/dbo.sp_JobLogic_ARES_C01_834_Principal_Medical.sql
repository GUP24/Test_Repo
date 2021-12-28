CREATE PROCEDURE stage.sp_JobLogic_ARES_C01_834_Principal_Medical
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
Purpose :	This Proc will run Job specific logic for the 834 data feed from **Employer** to **Carrier**

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins/Gopala		05/26/2006
		
History:	Eric Vaughn				02/08/2008	(TD#2858) Changed default HD04 value to 005:48079

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 72
SET		@intJobsID 			= 691
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_ARES_C01_834_Principal_Medical]	@intEmployersID, 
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

	SET 	@intEmployersID		= 72
	SET		@intJobsID 			= 691
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_ARES_C01_834_Principal_Medical'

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
					@varISA02 = '          ', 
					@varISA03 = '00', 
					@varISA04 = '          ', 
					@varISA05 = 'ZZ', 
					@varISA06 = '01-0278678', 
					@varISA07 = 'ZZ', 
					@varISA08 = '42-0127290', 
					@varISA11 = 'U', 
					@varISA12 = '00401', 
					@varISA13 = @varIsaID, 
					@varISA14 = '0', 
					@varISA16 = '>'

/************************
	GS
************************/
EXEC @numGsRecordID = sp_834_InsertGS	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
					@varGS01 = 'BE', 
					@varGS02 = '010278678', 
					@varGS03 = '42-0127290', 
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
EXEC sp_834_InsertBGN	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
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
/*
EXEC sp_834_InsertREF_TransactionSetPolicyNumber	@intEmployersID, @intJobsID, 
							@intLogLoadID, @intTestMode, 
							@varREF02 = '000000000000PM056110001', 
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
*/
							
/******************
	DTP - File Effective Date
******************/
DECLARE @varCurrentDate DateTime
SET @varCurrentDate = CONVERT(varchar, GETDATE(), 112)

EXEC sp_834_InsertDTP_FileEffectiveDate		@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,
						@varDTP01		= '007',
						-- @varDTP03		= '20000101',
						@varDTP03		= @varCurrentDate,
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
					'Ares Corporation', 		--@varN102, 
					'ZZ', 			--@varN103, 
					'943161428', 		--@varN104, 
					@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

										
/*******************
	1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
					'IN', 			--@varN101, 
					'Principal Life Insurance Company',	--@varN102, 
					'FI',			--@varN103, 
					'420127290',		--@varN104, 
					@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

/*******************
	1000 C - TPA / Broker Name
*******************/
EXEC @num1000C = sp_834_InsertN1_1000C_TPABrokerName	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
					'TV',			--@varN101, 
					'UnumProvident Campus',	--@varN102, 
					'FI',			--@varN103, 
					'010278678',		--@varN104, 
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




/***********************************************

	Richard W Collins		06/21/2005	
	
	Per TD #4238 Remove period (.) commas (,) and apostrophes (')
	from Name and Address fields.

	Jason V Carden			10/21/2005
	Per TD #324 Replaced BR(s) with UPDATE statements.  Added '-' and '`'.
	
***********************************************/
UPDATE DO 
SET NM103_Name_Last_Org_Name = REPLACE (REPLACE (REPLACE (REPLACE (REPLACE (NM103_Name_Last_Org_Name, '''', ''), '-', ''), ',', ''), '.', ''), '`', '')
FROM DATAOUT834NM1 DO
WHERE mapEmployersID = @intEmployersID
AND mapjobsid = @intJobsID
AND NM103_Name_Last_Org_Name LIKE '%[-,.`'']%'  
/*
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834NM1', 'NM103_Name_Last_Org_Name','.', ''
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834NM1', 'NM103_Name_Last_Org_Name',',', ''
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834NM1', 'NM103_Name_Last_Org_Name','''''', ''
*/
UPDATE DO 
SET NM104_Name_First = REPLACE (REPLACE (REPLACE (REPLACE (REPLACE (NM104_Name_First, '''', ''), '-', ''), ',', ''), '.', ''), '`', '')
FROM DATAOUT834NM1 DO
WHERE mapEmployersID = @intEmployersID
AND mapjobsid = @intJobsID
AND NM104_Name_First LIKE '%[-,.`'']%'
/*
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834NM1', 'NM104_Name_First','.', ''
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834NM1', 'NM104_Name_First',',', ''
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834NM1', 'NM104_Name_First','''''', ''
*/
UPDATE DO 
SET NM105_Name_Middle = REPLACE (REPLACE (REPLACE (REPLACE (REPLACE (NM105_Name_Middle, '''', ''), '-', ''), ',', ''), '.', ''), '`', '')
FROM DATAOUT834NM1 DO
WHERE mapEmployersID = @intEmployersID
AND mapjobsid = @intJobsID
AND NM105_Name_Middle LIKE '%[-,.`'']%'
/*
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834NM1', 'NM105_Name_Middle','.', ''
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834NM1', 'NM105_Name_Middle',',', ''
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834NM1', 'NM105_Name_Middle','''''', ''
*/
UPDATE DO 
SET NM106_Name_Prefix = REPLACE (REPLACE (REPLACE (REPLACE (REPLACE (NM106_Name_Prefix, '''', ''), '-', ''), ',', ''), '.', ''), '`', '')
FROM DATAOUT834NM1 DO
WHERE mapEmployersID = @intEmployersID
AND mapjobsid = @intJobsID
AND NM106_Name_Prefix LIKE '%[-,.`'']%'
/*
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834NM1', 'NM106_Name_Prefix','.', ''
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834NM1', 'NM106_Name_Prefix',',', ''
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834NM1', 'NM106_Name_Prefix','''''', ''
*/
UPDATE DO 
SET NM107_Name_Suffix = REPLACE (REPLACE (REPLACE (REPLACE (REPLACE (NM107_Name_Suffix, '''', ''), '-', ''), ',', ''), '.', ''), '`', '')
FROM DATAOUT834NM1 DO
WHERE mapEmployersID = @intEmployersID
AND mapjobsid = @intJobsID
AND NM107_Name_Suffix LIKE '%[-,.`'']%'
/*
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834NM1', 'NM107_Name_Suffix','.', ''
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834NM1', 'NM107_Name_Suffix',',', ''
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834NM1', 'NM107_Name_Suffix','''''', ''
*/
UPDATE DO 
SET N301_Address_Information = REPLACE (REPLACE (REPLACE (REPLACE (REPLACE (N301_Address_Information, '''', ''), '-', ''), ',', ''), '.', ''), '`', '')
FROM DataOut834N3 DO
WHERE mapEmployersID = @intEmployersID
AND mapjobsid = @intJobsID
AND N301_Address_Information LIKE '%[-,.`'']%'
/*
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834N3', 'N301_Address_Information','.', ''
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834N3', 'N301_Address_Information',',', ''
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834N3', 'N301_Address_Information','''''', ''
*/
UPDATE DO 
SET N302_Address_Information = REPLACE (REPLACE (REPLACE (REPLACE (REPLACE (N302_Address_Information, '''', ''), '-', ''), ',', ''), '.', ''), '`', '')
FROM DataOut834N3 DO
WHERE mapEmployersID = @intEmployersID
AND mapjobsid = @intJobsID
AND N302_Address_Information LIKE '%[-,.`'']%'
/*
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834N3', 'N302_Address_Information','.', ''
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834N3', 'N302_Address_Information',',', ''
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834N3', 'N302_Address_Information','''''', ''
*/
UPDATE DO 
SET N401_City_Name = REPLACE (REPLACE (REPLACE (REPLACE (REPLACE (N401_City_Name, '''', ''), '-', ''), ',', ''), '.', ''), '`', '')
FROM DataOut834N4 DO
WHERE mapEmployersID = @intEmployersID
AND mapjobsid = @intJobsID
AND N401_City_Name LIKE '%[-,.`'']%'
/*
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834N4', 'N401_City_Name','.', ''
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834N4', 'N401_City_Name',',', ''
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834N4', 'N401_City_Name','''''', ''
*/
UPDATE DO 
SET N402_State_Or_Prov_Code = REPLACE (REPLACE (REPLACE (REPLACE (REPLACE (N402_State_Or_Prov_Code, '''', ''), '-', ''), ',', ''), '.', ''), '`', '')
FROM DataOut834N4 DO
WHERE mapEmployersID = @intEmployersID
AND mapjobsid = @intJobsID
AND N402_State_Or_Prov_Code LIKE '%[-,.`'']%'
/*
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834N4', 'N402_State_Or_Prov_Code','.', ''
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834N4', 'N402_State_Or_Prov_Code',',', ''
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834N4', 'N402_State_Or_Prov_Code','''''', ''
*/
UPDATE DO 
SET N403_Postal_Code = REPLACE (REPLACE (REPLACE (REPLACE (REPLACE (N403_Postal_Code, '''', ''), '-', ''), ',', ''), '.', ''), '`', '')
FROM DataOut834N4 DO
WHERE mapEmployersID = @intEmployersID
AND mapjobsid = @intJobsID
AND N403_Postal_Code LIKE '%[-,.`'']%'
/*
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834N4', 'N403_Postal_Code','.', ''
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834N4', 'N403_Postal_Code',',', ''
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834N4', 'N403_Postal_Code','''''', ''
*/
UPDATE DO 
SET N404_Country_Code = REPLACE (REPLACE (REPLACE (REPLACE (REPLACE (N404_Country_Code, '''', ''), '-', ''), ',', ''), '.', ''), '`', '')
FROM DataOut834N4 DO
WHERE mapEmployersID = @intEmployersID
AND mapjobsid = @intJobsID
AND N404_Country_Code LIKE '%[-,.`'']%'
/*
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834N4', 'N404_Country_Code','.', ''
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834N4', 'N404_Country_Code',',', ''
exec sp_br_ReplaceField	@intEmployersID, @intJobsID, 'DataOut834N4', 'N404_Country_Code','''''', ''
*/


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




/*************************************************************************
	Pre track changes Job Logic  (normally all custom logic done HERE)
*************************************************************************/

/**********************************************

	Eric Vaughn		02/8/2008
	
	Set HD04 to 005:48079 when no other mapping
	has been made and a state code is displayed.

***********************************************/

UPDATE		HD
SET			HD.[HD04_Plan_Cvrg_Description] = '005:48079'
FROM		DataOut834HD HD
WHERE		HD.[mapJobsID] = @intJobsID
AND			Len(HD.[HD04_Plan_Cvrg_Description]) <= 2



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

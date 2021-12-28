CREATE PROCEDURE [Stage].[sp_JobLogic_Activision_C04_834_BCCA_Medical]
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
Purpose :	This Proc will run Job specific logic for the 834 data feed 
			from Activision to BCCA Medical

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Jason Carden		08/08/2005	Created

History:	Richard	W Collins	06/19/2006	Modified	TD #922 
			Converted to DP.NET
			
			Richard W Collins	08/03/2006	Modified	TD #1554
			Corrected Join for DTP348 Employee State change logic
			
			Richard W Collins	08/09/2006	Modified	TD #1548
			Added logic for custom foreign address mapping
Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 957
SET		@intJobsID 			= 731
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Activision_C04_834_BCCA_Medical]	@intEmployersID, 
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

	SET 	@intEmployersID		= 957
	SET		@intJobsID 			= 731
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Activision_C04_834_BCCA_Medical'

SET @varLogMsg = 'sp_834_GetInterchangeCtrlNumber'	

EXEC sp_834_GetInterchangeCtrlNumber 	@intEmployersID, 
					@intJobsID, 
					@varIsaID OUTPUT       
					
					
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	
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
SET @varLogMsg = '834 Header Mapping'		

EXEC @numIsaRecordID = sp_834_InsertISA	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
					@varISA01 = '00', 
					@varISA02 = '          ', 
					@varISA03 = '00', 
					@varISA04 = '          ', 
					@varISA05 = 'ZZ', 
					@varISA06 = 'FUNUM', 
					@varISA07 = '30', 
					@varISA08 = '940360524', 
					@varISA11 = 'U', 
					@varISA12 = '00401', 
					@varISA13 = '100000001', 
					@varISA14 = '0', 
					@varISA16 = '>'



/************************
	GS
************************/
EXEC @numGsRecordID = sp_834_InsertGS	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
					@varGS01 = 'BE', 
					@varGS02 = 'FUNUM', 
					@varGS03 = '940360524', 
					@varGS06 = '100000001', 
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

	

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg		




/*********************
	BGN
*********************/
SET @varLogMsg = '834 Transaction Set Policy'	

EXEC sp_834_InsertREF_TransactionSetPolicyNumber	@intEmployersID, @intJobsID, 
							@intLogLoadID, @intTestMode, 
							@varREF02 = '2022612', 
							@numIsaRecordID = @numIsaRecordID, 
							@numGsRecordID = @numGsRecordID, 
							@numStRecordID = @numStRecordID, 
							@numParentRecordID = @numStRecordID						



							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg								


													
/******************
	DTP - File Effective Date
******************/
/*
SET @varLogMsg = '834 File Effective Date'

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
						


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 	@varLogMsg							

	
*/

/*******************
	1000 A - Sponsor Name
*******************/
SET @varLogMsg = '834 Loop 1000 Mapping'

EXEC sp_834_InsertN1_1000A_SponsorName	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
					'P5', 			--@varN101, 
					'Activision', 		--@varN102, 
					'ZZ', 			--@varN103, 
					'942606438', 		--@varN104, 
					@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

										
/*******************
	1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
					'IN', 			--@varN101, 
					'BLUE SHIELD',	--@varN102, 
					'FI',			--@varN103, 
					'060300070',		--@varN104, 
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
	Coverage Level Custom Code per CG
*************************************************************************/

-- Employee
Update DataOut834HD Set
HD05_Coverage_Level_Code = 'EMP'
Where HD05_Coverage_Level_Code ='1'
And mapjobsID = @intjobsID

-- Family
Update DataOut834HD Set
HD05_Coverage_Level_Code = 'FAM'
Where HD05_Coverage_Level_Code ='25'
And mapjobsID = @intjobsID

-- Employee + 1
-- Coverage level 4, DependentID 1,8

Update DataOut834HD Set
HD05_Coverage_Level_Code = 'ECH'
Where HD05_Coverage_Level_Code ='4'
And mapjobsID = @intjobsID
And PersonsID in
(
   Select BAFFEM.PersonsID
   FROM DataOutSingleBAFFEmployees BAFFEM
     INNER JOIN DataOutSingleBAFFDependents BAFFDE 		
         ON BAFFEM.mapJobsID = BAFFDE.mapJobsID
         AND BAFFEM.PersonsMapperID = BAFFDE.PersonsMapperID
       Where DependentRelationID in (50,68,70,74)
 )

-- Employee + Spouse
-- Coverage level 4, DependentID 2
Update DataOut834HD Set
HD05_Coverage_Level_Code = 'ESP'
Where HD05_Coverage_Level_Code ='4'
And mapjobsID = @intjobsID
And PersonsID in
(
       Select BAFFEM.PersonsID
       FROM DataOutSingleBAFFEmployees BAFFEM
         INNER JOIN DataOutSingleBAFFDependents BAFFDE 		
           ON BAFFEM.mapJobsID = BAFFDE.mapJobsID
           AND BAFFEM.PersonsMapperID = BAFFDE.PersonsMapperID
       Where DependentRelationID IN (2, 8)
 )


/*************************************************************************
		834 Conversions
*************************************************************************/
SET @varLogMsg = '834 Conversions for Job'

EXEC sp_834_Conversion		@intJobsID



IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg



/*************************************************************************
	834 Field Conversions
*************************************************************************/

SET @varLogMsg = '834 Field Conversions'

EXEC sp_834_FieldConversion	@intEmployersID, @intJobsID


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


/*************************************************************************
	Update DTP03_Date_Time_Period (CoverageBeginDate)
	when N402_State_Or_Prov_Code (State) changes
	
	TD #1544 --Added Join "AND DOHD.MapperID  = DON4.MapperID"
*************************************************************************/
/*************************************************************************
TD #1758 Updated DTP*348 logic to set a minimum date of 9/1/2006 and
max of greatest of 9/1/2006, AddressChangeDate and CoverageBeginDate
*************************************************************************/

-- Employee

UPDATE DODTP
--SET DTP03_Date_Time_Period = convert(varchar, cast(BAFFEC.DataChangeDate as datetime), 112)
SET DTP03_Date_Time_Period = convert(varchar, dbo.mapMax3Date(cast('09/01/2006' as datetime), cast(BAFFEC.CoverageBeginDate as datetime), BAFFEM.AddressChangeDate), 112)
FROM 	DataOut834HD DOHD
		INNER JOIN	DataOut834N4 DON4
			ON	DOHD.mapJobsID = DON4.mapJobsID
			AND DOHD.MapperID  = DON4.MapperID
		INNER JOIN	ArchiveDataOut834N4 ADON4 
			ON 	DON4.mapJobsID 	= ADON4.mapJobsID
			AND DON4.mapperID 	= ADON4.mapperID
			AND ISNULL(DON4.N402_State_Or_Prov_Code,'') != ISNULL(ADON4.N402_State_Or_Prov_Code,'')
		--
		INNER JOIN DataOutSingleBAFFEmployees BAFFEM
		ON DOHD.mapJobsID = BAFFEM.mapJobsID
		AND DOHD.mapperID = BAFFEM.mapperID
		--
		INNER JOIN DataOutSingleBAFFEmployeeCoverage BAFFEC
			ON DOHD.mapJobsID = BAFFEC.mapJobsID
			AND DOHD.mapperID = BAFFEC.mapperID
			AND BAFFEC.ProductsID = '1'
		INNER JOIN DataOut834DTP DODTP
			ON DODTP.mapJobsID = BAFFEC.mapJobsID
			AND DODTP.mapperID = BAFFEC.mapperID
			AND DODTP.DTP01_Date_Time_Qualifier = '348'
WHERE 
		DOHD.mapJobsID = @intJobsID


-- Dependent

UPDATE 	DODTP
--SET DTP03_Date_Time_Period = convert(varchar, cast(BAFFDC.DataChangeDate as datetime), 112)
SET DTP03_Date_Time_Period = convert(varchar, dbo.mapMax3Date(cast('09/01/2006' as datetime), cast(BAFFDC.CoverageBeginDate as datetime), BAFFEM.AddressChangeDate), 112)
FROM	DataOut834HD DOHD
		INNER JOIN DataOut834N4 DON4
			ON DOHD.mapJobsID = DON4.mapJobsID
			AND DOHD.MapperID  = DON4.MapperID
		INNER JOIN ArchiveDataOut834N4 ADON4
			ON DON4.mapJobsID = ADON4.mapJobsID
			AND DON4.mapperID = ADON4.mapperID
			AND ISNULL(DON4.N402_State_Or_Prov_Code,'') != ISNULL(ADON4.N402_State_Or_Prov_Code,'')
		--
		INNER JOIN DataOutSingleBAFFEmployees BAFFEM
		ON DOHD.mapJobsID = BAFFEM.mapJobsID
		AND DOHD.mapperID = BAFFEM.mapperID
		--
		INNER JOIN DataOutSingleBAFFDependentCoverage BAFFDC 
			ON DOHD.mapJobsID = BAFFDC.mapJobsID
			AND DOHD.mapperID = BAFFDC.mapperID
			AND BAFFDC.ProductsID = '1'
		INNER JOIN DataOut834DTP DODTP 
			ON DODTP.mapJobsID = BAFFDC.mapJobsID
			AND DODTP.mapperID = BAFFDC.mapperID
			AND DODTP.DTP01_Date_Time_Qualifier = '348'
WHERE DOHD.mapJobsID = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
TD #1758 Updated DTP*348 logic to set 1st of next month if day > 1
*************************************************************************/
SET @varLogMsg = '834 Pre Track Changes Job Logic-DTP348'

UPDATE DODTP
SET DTP03_Date_Time_Period =
CASE WHEN DATEPART(day,cast(DODTP.DTP03_Date_Time_Period as datetime)) > 1
THEN DATEADD(day, -(DATEPART(day,cast(DODTP.DTP03_Date_Time_Period as datetime)))+1, DATEADD(month, 1, cast(DODTP.DTP03_Date_Time_Period as datetime)))
ELSE DODTP.DTP03_Date_Time_Period
END
FROM DataOut834DTP DODTP
WHERE DODTP.mapJobsID = @intJobsID
AND DODTP.DTP03_Date_Time_Period is not NULL
AND DODTP.DTP01_Date_Time_Qualifier = '348'


IF @@ERROR != 0
BEGIN
SET @intError = 10
GOTO ERRORHANDLER
END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
	Custom Foreign Address Mapping 
	
	TD #1548
*************************************************************************/
SET @varLogMsg = 'Custom Foreign Address Mapping - Subscriber N4'

UPDATE	N4
SET		[N401_City_Name]			= BAFFEM.[Country] + ' ' + BAFFEM.[ZipCode],
		[N402_State_Or_Prov_Code] 	= 'ZZ',
		[N403_Postal_Code] 			= '00000-0000',
		[AdditionalInformation]		= 'FC Address'
FROM	DataOut834N4 N4
		INNER JOIN DataOutSingleBAFFEmployees BAFFEM
			ON	BAFFEM.[mapJobsID] 	= 	N4.[mapJobsID]
			AND BAFFEM.[PersonsID]  =	N4.[PersonsID] 
WHERE	N4.[mapJobsID] = @intJobsID
AND		N4.[IsSubscriber]  = 1
AND		BAFFEM.[State] = 'FC'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


SET @varLogMsg = 'Custom Foreign Address Mapping - Dependent N4'

UPDATE	N4
SET		[N401_City_Name]			= BAFFDE.[Country] + ' ' + BAFFDE.[ZipCode],
		[N402_State_Or_Prov_Code] 	= 'ZZ',
		[N403_Postal_Code] 			= '00000-0000',
		[AdditionalInformation]		= 'FC Address'
FROM	DataOut834N4 N4
		INNER JOIN DataOutSingleBAFFEmployees BAFFEM
			ON	BAFFEM.[mapJobsID] 		= 	N4.[mapJobsID]
			AND BAFFEM.[PersonsID]  	=	N4.[PersonsID] 
		INNER JOIN DataOutSingleBAFFDependents BAFFDE
			ON	BAFFDE.[mapJobsID] 		=	N4.[mapJobsID]
			AND	BAFFDE.[PersonsID] 		=	N4.[PersonsID]
			AND	BAFFDE.[DependentsMapperID]	=	N4.[DependentsMapperID]
WHERE	N4.[mapJobsID] = @intJobsID
AND		N4.[IsSubscriber]  = 0
AND		BAFFDE.[State] = 'FC'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR



SET @varLogMsg = 'Custom Foreign Address Mapping - Subscriber N3'

UPDATE	N3
SET		[N302_Address_Information]	= BAFFEM.[City]
FROM	DataOut834N3 N3
		INNER JOIN DataOutSingleBAFFEmployees BAFFEM
			ON	BAFFEM.[mapJobsID] 	= 	N3.[mapJobsID]
			AND BAFFEM.[PersonsID]  =	N3.[PersonsID] 
		INNER JOIN DataOut834N4 N4
			ON	N4.[mapJobsID]		=	N3.[mapJobsID]
			AND N4.[PersonsID]		=	N3.[PersonsID]
WHERE	N3.[mapJobsID] = @intJobsID
AND		N3.[IsSubscriber]  = 1
AND		N4.[AdditionalInformation] = 'FC Address'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR



SET @varLogMsg = 'Custom Foreign Address Mapping - Dependent N3'

UPDATE	N3
SET		[N302_Address_Information]	= BAFFEM.[City]
FROM	DataOut834N3 N3
		INNER JOIN DataOutSingleBAFFEmployees BAFFEM
			ON	BAFFEM.[mapJobsID] 		= 	N3.[mapJobsID]
			AND BAFFEM.[PersonsID]  	=	N3.[PersonsID] 
		INNER JOIN DataOutSingleBAFFDependents BAFFDE
			ON	BAFFDE.[mapJobsID] 			=	N3.[mapJobsID]
			AND	BAFFDE.[PersonsID] 			=	N3.[PersonsID]
			AND	BAFFDE.[DependentsMapperID]	=	N3.[DependentsMapperID]	
		INNER JOIN DataOut834N4 N4
			ON	N4.[mapJobsID]			=	N3.[mapJobsID]
			AND N4.[PersonsID]			=	N3.[PersonsID]
WHERE	N3.[mapJobsID] = @intJobsID
AND		N3.[IsSubscriber]  = 0
AND		N4.[AdditionalInformation] = 'FC Address'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

/*************************************************************************
	834 Track Changes
*************************************************************************/
SET @varLogMsg = '834 Track Changes'	

EXEC sp_TrackChanges_834_Standard	@intEmployersID, @intJobsID, @intTestMode, @intLogLoadID, @intAuditMode
					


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
SET @varLogMsg = '834 Trailer Records'

EXEC sp_834_InsertSE	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
			@varSE02 	= @varStID, 
			@numIsaRecordID = @numIsaRecordID, 
			@numGsRecordID 	= @numGsRecordID, 
			@numStRecordID 	= @numStRecordID, 
			@numParentRecordID = @numStRecordID--@numGsRecordID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	
/************************
	GE
************************/
EXEC sp_834_InsertGE	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
			@varGE02 	= @varGsID, 
			@numIsaRecordID = @numIsaRecordID, 
			@numGsRecordID 	= @numGsRecordID, 
			@numParentRecordID = @numGsRecordID--@numIsaRecordID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	
/************************
	IEA
************************/
EXEC sp_834_InsertIEA	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,
			@varIEA02 = @varIsaID,
			@numIsaRecordID = @numIsaRecordID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg	


/************************
Update the RecordID's (ParentRecordID)
************************/
SET @varLogMsg = '834 Update Linked RecordIDs'

EXEC sp_834_Update_Linked_RecordID	@intEmployersID, 
					@intJobsID, 
					8 --8 is the INS Loop



					
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg		

/************************
Update the Count for SE
************************/
SET @varLogMsg = '834 Update Count for SE'
					
EXEC sp_834_UpdateCountForSE		@intEmployersID, 
									@intJobsID
				
									


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg	



RETURN


ERRORHANDLER:
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)


	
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

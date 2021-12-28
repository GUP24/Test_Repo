   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_DATAOUT_Brevard_County_C02_834_Health_Plans_Medical]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_DATAOUT_Brevard_County_C02_834_Health_Plans_Medical]
GO



CREATE PROCEDURE dbo.sp_DATAOUT_Brevard_County_C02_834_Health_Plans_Medical
								(
								@intEmployersID 	as int, 
								@intJobsID 			as int,
								@intFileLoadLogID	as int,
								@intTestMode		as int,
								@intAuditMode		as int
								)


AS


/******************************************************************
Purpose :	This Proc will do a 834 Pull
			
			sp name and filename will be like 
			sp_DATAOUT_Brevard_County_C02_834_Health Plans_Medical
				
Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards	10/1/2003

History:	Christopher Richards	10/1/2003	Created
	
			Nathan Johnson			04/30/2004	Modified
			Changed @varIsaID to use sp_834_GetInterchangeCtrlNumber
			
			Richard W Collins		08/30/2005	Modified
			Per TD #4671 modified to send Product 1, opt 8 in a seperate ST/SE loop
			

Notes:		

Sample:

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
DECLARE	@varISA08				varchar(20)
DECLARE	@varGS03				varchar(60)

DECLARE	@varCurrentDate			varchar(30)
DECLARE	@varFileEffectiveDate	varchar(30)

/*
DECLARE	@intEmployersID 	as int, 
		@intJobsID 			as int,
		@intFileLoadLogID	as int,
		@intTestMode		as int,
		@intAuditMode		as int
SELECT	@intEmployersID 	= 24, 
		@intJobsID 			= 357,
		@intFileLoadLogID	= -1,
		@intTestMode		= 0,
		@intAuditMode		= 0
*/

SET NOCOUNT ON

--SET	@varIsaID = '000000001'
EXEC sp_834_GetInterchangeCtrlNumber 	@intEmployersID, 
					@intJobsID, 
					@varIsaID OUTPUT       
SET	@varGsID = '1'
SET	@varStID = '0001'
SET	@varFileEffectiveDate = CONVERT(varchar,GETDATE(),112)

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

SET @varISA08 = ''
IF @intTestMode = 1
 SET @varISA08 = 'T'
 
SET @varGS03 = ''
IF @intTestMode = 1
 SET @varGS03 = 'BCBCC'
ELSE
 	IF @intTestMode = 0
		SET @varGS03 = 'Brevard Commissioners'
		
		



/*************************************************************************
CLEAR MAP ERROR'S TABLE and other DataOut Tables
*************************************************************************/
EXEC sp_br_DeleteTablesForJob	@intEmployersID, 
								@intJobsID


/*******************************
		ISA
*******************************/
EXEC @numIsaRecordID = sp_834_InsertISA	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
										@varISA01 = '00', 
										@varISA02 = '', 
										@varISA03 = '00', 
										@varISA04 = '', 
										@varISA05 = '30', 
										@varISA06 = '01-0278678 ', 
										@varISA07 = 'ZZ', 
										@varISA08 = '59-3401737',
										@varISA11 = 'U', 
										@varISA12 = '00401', 
										@varISA13 = @varIsaID, 
										@varISA14 = '1', 
										@varISA16 = ':'

/************************
	GS
************************/
EXEC @numGsRecordID = sp_834_InsertGS	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
										@varGS01 = 'BE', 
										@varGS02 = '59-6000523', 
										@varGS03 = 'Brevard County', 
										@varGS06 = @varGsID, 
										@varGS07 = 'X', 
										@varGS08 = '004010X095A1', 
										@numIsaRecordID = @numIsaRecordID, 
										@numParentRecordID = @numIsaRecordID

/***********************
	ST
***********************/
EXEC @numStRecordID = sp_834_InsertST	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
										@varST02 = @varStID, 
										@numIsaRecordID = @numIsaRecordID, 
										@numGsRecordID = @numGsRecordID, 
										@numParentRecordID = @numGsRecordID

/*********************
	BGN
*********************/
EXEC sp_834_InsertBGN	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
						@varBGN01 = '00', 
						@varBGN08 = @varBGN08, 
						@intSendTimeCode = 1, 
						@numIsaRecordID = @numIsaRecordID, 
						@numGsRecordID = @numGsRecordID, 
						@numStRecordID = @numStRecordID, 
						@numParentRecordID = @numStRecordID
						
/*********************
	REF
*********************/

EXEC sp_834_InsertREF_TransactionSetPolicyNumber	@intEmployersID, @intJobsID, 
													@intFileLoadLogID, @intTestMode, 
													@varREF02 = 'TPA100', 
													@numIsaRecordID = @numIsaRecordID, 
													@numGsRecordID = @numGsRecordID, 
													@numStRecordID = @numStRecordID, 
													@numParentRecordID = @numStRecordID						

/******************
	DTP - File Effective Date
******************/
/*
EXEC sp_834_InsertDTP_FileEffectiveDate		@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,
											@varDTP01			= '007',
											@varDTP03			= @varFileEffectiveDate
											@numIsaRecordID = @numIsaRecordID, 
											@numGsRecordID = @numGsRecordID, 
											@numStRecordID = @numStRecordID, 
											@numParentRecordID = @numStRecordID
*/
/*******************
	1000 A - Sponsor Name
*******************/
EXEC sp_834_InsertN1_1000A_SponsorName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
										'P5', 			--@varN101, 
										'Brevard County, BOCC',	--@varN102, 
										'ZZ', 			--@varN103, 
										'59-6000523', 	--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

										
/*******************
	1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
										'IN', 			--@varN101, 
										'Health First HMO',  --@varN102, 
										'FI',			--@varN103, 
										'593401737',	--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

/*******************
	1000 C - TPA / Broker Name
*******************/
EXEC @num1000C = sp_834_InsertN1_1000C_TPABrokerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
														'TV',					--@varN101, 
														'UNUMPROVIDENT CAMPUS',	--@varN102, 
														'FI',					--@varN103, 
														'01-0278678',			--@varN104, 
														@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID


/************************************************
	***************************************
		Insert the Dynamic Mapping Group 1
	***************************************
************************************************/
EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intFileLoadLogID, 
							1

--Don't send PCP if there is none
UPDATE	DO
SET		IncludeInFile = 99
FROM	DataOut834NM1 DO
WHERE	mapJobsID = @intJobsID
AND		mapSegmentID = 53
AND		NM109_ID_Code IS NOT NULL
AND		NM109_ID_Code = '0000'

--Conversions
EXEC sp_834_Conversion		@intJobsID

EXEC sp_834_FieldConversion	@intEmployersID, 
							@intJobsID


/***************************************/
/*** Update the Reporting Code ***/
/***************************************/

--Track Changes
EXEC sp_TrackChanges_834_Standard	@intEmployersID, 
									@intJobsID,
									@intTestMode,
									@intFileLoadLogID,
									@intAuditMode
							

/************************
	SE
************************/
EXEC sp_834_InsertSE	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
						@varSE02 = @varStID, 
						@numIsaRecordID = @numIsaRecordID, 
						@numGsRecordID = @numGsRecordID, 
						@numStRecordID = @numStRecordID, 
						@numParentRecordID = @numStRecordID--@numGsRecordID

/************************
	GE
************************/
EXEC sp_834_InsertGE	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
						@varGE02 = @varGsID, 
						@numIsaRecordID = @numIsaRecordID, 
						@numGsRecordID = @numGsRecordID, 
						@numParentRecordID = @numGsRecordID--@numIsaRecordID

/************************
	IEA
************************/
EXEC sp_834_InsertIEA	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,
						@varIEA02 = @varIsaID,
						@numIsaRecordID = @numIsaRecordID



												
/************************
	Richard W Collins		08/30/2005	Modified
	Per TD #4671 modified to send Product 1, opt 8 in a seperate ST/SE loop
************************/

SET @varStID = '0002'
/* ST  **/  
EXEC @numStRecordID = sp_834_InsertST @intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,   
         @varST02 = @varStID,   
         @numIsaRecordID = @numIsaRecordID,   
         @numGsRecordID = @numGsRecordID,   
         @numParentRecordID = @numGsRecordID  
/*** BGN  **/  
EXEC sp_834_InsertBGN @intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,   
		@varBGN01 = '00',   
		@varBGN08 = @varBGN08,   
		@intSendTimeCode = 1,   
		@numIsaRecordID = @numIsaRecordID,   
		@numGsRecordID = @numGsRecordID,   
		@numStRecordID = @numStRecordID,   
		@numParentRecordID = @numStRecordID  
/*** REF ***/  
EXEC sp_834_InsertREF_TransactionSetPolicyNumber @intEmployersID, @intJobsID,   
	    @intFileLoadLogID, @intTestMode,   
	    @varREF02 = 'TPA102',   
	    @numIsaRecordID = @numIsaRecordID,   
	    @numGsRecordID = @numGsRecordID,   
	    @numStRecordID = @numStRecordID,   
	    @numParentRecordID = @numStRecordID        
/*** 1000 A - Sponsor Name   *******************/  
EXEC sp_834_InsertN1_1000A_SponsorName @intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,   
		'P5', 			--@varN101, 
		'Brevard County Group 1',	--@varN102, 
		'ZZ', 			--@varN103, 
		'59-6000523', 	--@varN104, 
    	@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID  
/******************* 1000 B - Payer Name   *******************/  
EXEC sp_834_InsertN1_1000B_PayerName @intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,   
		'IN', 			--@varN101, 
		'Health First HMO',  --@varN102, 
		'FI',			--@varN103, 
		'593401737',	--@varN104, 
         @numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID  
/******************* 1000 C - TPA / Broker Name *******************/  
EXEC @num1000C = sp_834_InsertN1_1000C_TPABrokerName @intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,   
		'TV',					--@varN101, 
		'UNUMPROVIDENT CAMPUS',	--@varN102, 
		'FI',					--@varN103, 
		'01-0278678',			--@varN104, 
        @numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID  
/************************ SE ************************/  
EXEC sp_834_InsertSE @intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,   
         @varSE02 = @varStID,   
         @numIsaRecordID = @numIsaRecordID,   
         @numGsRecordID = @numGsRecordID,   
         @numStRecordID = @numStRecordID,   
         @numParentRecordID = @numStRecordID--@numGsRecordID  
    

UPDATE 	DO
SET  	DO.[StRecordID]   = @numStRecordID,  
     	DO.[ParentRecordID]  = @numStRecordID  
FROM 	DataOut834INS DO
     	INNER JOIN 	DataOutSingleBAFFEmployees EM  
      	ON 	DO.[mapJobsID] 			= EM.[mapJobsID]
      	AND DO.[PersonsMapperID] 	= EM.[PersonsMapperID]
      	INNER JOIN	DataOutSingleBAFFEmployeeCoverage EC
      	ON 	EC.[mapJobsID] 			= EM.[mapJobsID]
      	AND EC.[PersonsMapperID] 	= EM.[PersonsMapperID]
WHERE	DO.[mapJobsID] = @intJobsID  
AND  	EC.ProductsID = 1
AND 	EC.OptionsID = 8

-- Update GE to 2 if we have added any new ST/SE loops
IF EXISTS (SELECT *
			FROM 	DataOut834INS DO
     			INNER JOIN 	DataOutSingleBAFFEmployees EM  
      			ON 	DO.[mapJobsID] 			= EM.[mapJobsID]
				AND DO.[PersonsMapperID] 	= EM.[PersonsMapperID]
				INNER JOIN	DataOutSingleBAFFEmployeeCoverage EC
				ON 	EC.[mapJobsID] 			= EM.[mapJobsID]
				AND EC.[PersonsMapperID] 	= EM.[PersonsMapperID]
				WHERE	DO.[mapJobsID] = @intJobsID  
				AND  	EC.ProductsID = 1
				AND 	EC.OptionsID = 8
			)
BEGIN
	UPDATE	GE
	SET	GE.[GE01_Number_Of_TS_Included] = '2'
	FROM    DataOut834GE GE
	WHERE	mapJobsID = @intJobsID
END

/************************
	End TD #4671 mods
************************/     
 


/************************
Update the RecordID's (ParentRecordID)
************************/
EXEC sp_834_Update_Linked_RecordID	@intEmployersID, 
									@intJobsID, 
									8 --8 is the INS Loop

EXEC sp_834_UpdateCountForSE		@intEmployersID, 
									@intJobsID
								

--Archive the data in the Tables
EXEC sp_br_Archive834DataOut		@intJobsID,
									@intTestMode


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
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
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Invalid NULL for AuditMode'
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

GO


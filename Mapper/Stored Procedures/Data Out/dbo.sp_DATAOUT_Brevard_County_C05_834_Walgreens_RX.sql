create procedure stage.sp_DATAOUT_Brevard_County_C05_834_Walgreens_RX
        (  
        @intEmployersID  as int,   
        @intJobsID    as int,  
        @intFileLoadLogID as int,  
        @intTestMode  as int,  
        @intAuditMode  as int  
        )  
  
  
AS  
  
  
/******************************************************************  
Purpose : This Proc will do a 834 Pull  
     
   sp name and filename will be like   
    sp_DataOut_Brevard_County_C08_834_Comp Benefits_Vision  
      
Inputs  :   EmployersID  
   JobID  
    
Returns :   None  
  
Authors : 	Christopher Richards 	10/1/2003  
  
History: 	Christopher Richards 	10/1/2003 		Created

			Jason Carden			10/7/2005		Modified Per TD #270
													-Added UPDATE statement for REF02_Reference_Ident
													-Included sp_834_CopyREF
											
			Richard W Collins		10/28/2005		Modified per TD #360 - Changed Member Identification # from 0K2137 to 0K3722 
													ITG #31101
													
			Richard W Collins		10/31/2005		Modified per TD #384 - Added New AdditionalInformation to the copied REF loops for 
													Changed Member Identification # (ITG #31101)
													
			  
  
Notes:    
  
Sample:  
  
*******************************************************************/  
  
DECLARE @intError    int  
DECLARE @varMessage    varchar(255)  
DECLARE @varSPName    varchar(50)  
  
DECLARE @numIsaRecordID   numeric  
DECLARE @numGsRecordID   numeric  
DECLARE @numStRecordID   numeric  
DECLARE @num1000C    numeric  
  
DECLARE @varIsaID    varchar(15)  
DECLARE @varGsID    varchar(15)  
DECLARE @varStID    varchar(15)  
  
DECLARE @varBGN08    varchar(2)  
DECLARE @varISA08    varchar(20)  
DECLARE @varGS03    varchar(60)  
  
DECLARE @varCurrentDate   varchar(30)  
DECLARE @varFileEffectiveDate varchar(30)  
DECLARE @intSTCount    int  
  
/*  
DECLARE @intEmployersID  as int,   
  @intJobsID    as int,  
  @intFileLoadLogID as int,  
  @intTestMode  as int,  
  @intAuditMode  as int  
SELECT @intEmployersID  = 24,   
  @intJobsID    = 357,  
  @intFileLoadLogID = -1,  
  @intTestMode  = 0,  
  @intAuditMode  = 0  
*/  
  
SET NOCOUNT ON  
  
SET @varIsaID = '000000001'  
SET @varGsID = '1'  
SET @varStID = '0001'  
SET @varFileEffectiveDate = CONVERT(varchar,GETDATE(),112)  
  
IF @intAuditMode IS NULL  
 BEGIN  
  SET @intError = 2  
  GOTO ERRORHANDLER  
 END  
  
SET @varBGN08 = ''  
IF @intAuditMode = 1  
 SET @varBGN08 = '4'  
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
EXEC sp_br_DeleteTablesForJob @intEmployersID,   
        @intJobsID  
  
  
/*******************************  
  ISA  
*******************************/  
EXEC @numIsaRecordID = sp_834_InsertISA @intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,   
          @varISA01 = '00',   
          @varISA02 = '',   
          @varISA03 = '00',   
          @varISA04 = '',   
          @varISA05 = 'ZZ',   
          @varISA06 = '6201CTYBRE',   
          @varISA07 = 'ZZ',   
          @varISA08 = '03WHI834',  
          @varISA11 = 'U',   
          @varISA12 = '00401',   
          @varISA13 = @varIsaID,   
          @varISA14 = '1',   
          @varISA16 = '>'  
  
/************************  
 GS  
************************/  
EXEC @numGsRecordID = sp_834_InsertGS @intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,   
          @varGS01 = 'BE',   
          @varGS02 = '01-0278678',   
          @varGS03 = 'WHI',   
          @varGS06 = @varGsID,   
          @varGS07 = 'X',   
          @varGS08 = '004010X095A1',   
          @numIsaRecordID = @numIsaRecordID,   
          @numParentRecordID = @numIsaRecordID  
  
/***********************  
 ST  
***********************/  
EXEC @numStRecordID = sp_834_InsertST @intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,   
          @varST02 = @varStID,   
          @numIsaRecordID = @numIsaRecordID,   
          @numGsRecordID = @numGsRecordID,   
          @numParentRecordID = @numGsRecordID  
  
/*********************  
 BGN  
*********************/  
EXEC sp_834_InsertBGN @intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,   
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
  
EXEC sp_834_InsertREF_TransactionSetPolicyNumber @intEmployersID, @intJobsID,   
             @intFileLoadLogID, @intTestMode,   
             @varREF02 = '6201',   
             @numIsaRecordID = @numIsaRecordID,   
             @numGsRecordID = @numGsRecordID,   
             @numStRecordID = @numStRecordID,   
             @numParentRecordID = @numStRecordID        
  
/******************  
 DTP - File Effective Date  
******************/  
/*  
EXEC sp_834_InsertDTP_FileEffectiveDate  @intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,  
           @varDTP01   = '007',  
           @varDTP03   = @varFileEffectiveDate  
           @numIsaRecordID = @numIsaRecordID,   
           @numGsRecordID = @numGsRecordID,   
           @numStRecordID = @numStRecordID,   
           @numParentRecordID = @numStRecordID  
*/  
/*******************  
 1000 A - Sponsor Name  
*******************/  
EXEC sp_834_InsertN1_1000A_SponsorName @intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,   
          'P5',    --@varN101,   
          'Brevard County, BOCC', --@varN102,   
          'ZZ',    --@varN103,   
          '59-6000523',  --@varN104,   
          @numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID  
  
            
/*******************  
 1000 B - Payer Name  
*******************/  
EXEC sp_834_InsertN1_1000B_PayerName @intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,   
          'IN',    --@varN101,   
          '',  --@varN102,   
          'FI',   --@varN103,   
          '36-4049815', --@varN104,   
          @numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID  
  
/*******************  
 1000 C - TPA / Broker Name  
*******************/  
EXEC @num1000C = sp_834_InsertN1_1000C_TPABrokerName @intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,   
              'TV',     --@varN101,   
              'UNUMPROVIDENT CAMPUS', --@varN102,   
              'FI',     --@varN103,   
              '01-0278678',   --@varN104,   
              @numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID  
  
  
/************************************************  
 ***************************************  
  Insert the Dynamic Mapping Group 1  
 ***************************************  
************************************************/  
EXEC sp_br_DynamicMapping @intEmployersID,   
       @intJobsID,   
       @intFileLoadLogID,   
       1  
  
  
--Conversions  
EXEC sp_834_Conversion  @intJobsID  
  
EXEC sp_834_FieldConversion @intEmployersID,   
       @intJobsID  
  
UPDATE DO  
SET  REF03_Description = NULL  
FROM DataOut834REF DO  
WHERE mapJobsID = @intJobsID  
  
/*****************************************
	Write Update and Insert
*****************************************/
UPDATE DO
SET DO.[REF02_Reference_Ident] = '0B6201',
	DO.[ProcessOrder] = 1
from DataOutSingleBAFFEmployees BAFFEM
INNER JOIN DataOut834REF DO 	ON BAFFEM.[mapEmployersID] = DO.[mapEmployersID]
				AND BAFFEM.[mapJobsID] = DO.[mapJobsID]
				AND BAFFEM.[MapperID] = DO.[SubscriberMapperID]
WHERE DO.[mapJobsID] = @intJobsID
AND DO.[mapLoopID] = 8
AND DO.[mapSegmentID] = 12
AND DO.[isSubscriber] = 1
AND DO.[REF01_Reference_Ident_Qual] = 'ZZ'
AND BAFFEM.[ClassID] IN ('4','5')

UPDATE DO
SET DO.[REF02_Reference_Ident] = '0B6201',
	DO.[ProcessOrder] = 1
from DataOutSingleBAFFEmployees BAFFEM
INNER JOIN DataOut834REF DO 	ON BAFFEM.[mapEmployersID] = DO.[mapEmployersID]
				AND BAFFEM.[mapJobsID] = DO.[mapJobsID]
				AND BAFFEM.[MapperID] = DO.[SubscriberMapperID]
INNER JOIN DataOutSingleBAFFDependents BAFFDE 	ON BAFFEM.[mapEmployersID] = BAFFDE.[mapEmployersID]
				AND BAFFEM.[mapJobsID] = BAFFDE.[mapJobsID]
				AND BAFFEM.[PersonsID] = BAFFDE.[PersonsID]
WHERE DO.[mapJobsID] = @intJobsID
AND DO.[mapLoopID] = 8
AND DO.[mapSegmentID] = 12
AND DO.[isSubscriber] = 0
AND BAFFDE.[DependentRelationID] IN ('2','8')
AND DO.[REF01_Reference_Ident_Qual] = 'ZZ'
AND BAFFEM.[ClassID] IN ('5','9')

/**********************************************************
	Insert new REF*ZZ
	-- TD #384
	-- Added new AdditionalInformation values to distinguish between
		REF*ZZ loops.  The 1st REF*ZZ AdditionalInformation = 'ZZ'
		the 2nd = 'ZZ2' and the 3rd 'ZZ3'
**********************************************************/
EXEC sp_834_CopyREF @intJobsID, 8, 12, 'ZZ', '0B6201', '0K3722', 'ZZ2',2
EXEC sp_834_CopyREF @intJobsID, 8, 12, 'ZZ', '0B6201', '0M1', 'ZZ3',3

/***************************************/  
/*** Update the Reporting Code ***/  
/***************************************/  
  
--Track Changes  
EXEC sp_TrackChanges_834_Standard @intEmployersID,   
         @intJobsID,  
         @intTestMode,  
         @intFileLoadLogID,  
         @intAuditMode  
         
  
/************************  
 SE  
************************/  
EXEC sp_834_InsertSE @intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,   
      @varSE02 = @varStID,   
      @numIsaRecordID = @numIsaRecordID,   
      @numGsRecordID = @numGsRecordID,   
      @numStRecordID = @numStRecordID,   
      @numParentRecordID = @numStRecordID--@numGsRecordID  
  
/************************  
 GE  
************************/  
EXEC sp_834_InsertGE @intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,   
      @varGE02 = @varGsID,   
      @numIsaRecordID = @numIsaRecordID,   
      @numGsRecordID = @numGsRecordID,   
      @numParentRecordID = @numGsRecordID--@numIsaRecordID  
  
/************************  
 IEA  
************************/  
EXEC sp_834_InsertIEA @intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,  
      @varIEA02 = @varIsaID,  
      @numIsaRecordID = @numIsaRecordID  
  
  


/*************  
Create the duplicate ST's per location  

-- Get only members of the file which have coverage
************/  
DECLARE Csr CURSOR FOR  
SELECT  DISTINCT BAFFEM.LocationName  
FROM	DataOut834INS INS 
		INNER JOIN DataOutSingleBAFFEmployees BAFFEM 
					ON	INS.[mapJobsID] = BAFFEM.[mapJobsID]
					AND	INS.[MapperID] 	= BAFFEM.[MapperID]
					AND	INS.[IsSubscriber] = 1
					AND	INS.[IncludeInFile] = 1
WHERE   BAFFEM.mapJobsID = @intJobsID
Order By BAFFEM.LocationName ASC
  
DECLARE  
    @varLocName varchar(100), @intPass int  
      
SET @intPass = 0  
  
SET NOCOUNT ON  
OPEN Csr  
FETCH NEXT FROM Csr INTO @varLocName  
WHILE (@@fetch_status <> -1)  
BEGIN  
  
    IF (@@FETCH_STATUS <> -2)  
  
    BEGIN  
  
 IF @intPass > 0  
  BEGIN  
   SET @varStID = '000' + CAST((@intPass + 1) as varchar)  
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
                @varREF02 = '6201',   
                @numIsaRecordID = @numIsaRecordID,   
                @numGsRecordID = @numGsRecordID,   
                @numStRecordID = @numStRecordID,   
                @numParentRecordID = @numStRecordID        
   /*** 1000 A - Sponsor Name   *******************/  
   EXEC sp_834_InsertN1_1000A_SponsorName @intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,   
             'P5',    --@varN101,   
             'Brevard County, BOCC', --@varN102,   
             'ZZ',    --@varN103,   
             '59-6000523',  --@varN104,   
             @numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID  
   /******************* 1000 B - Payer Name   *******************/  
   EXEC sp_834_InsertN1_1000B_PayerName @intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,   
             'IN',    --@varN101,   
             '',  --@varN102,   
             'FI',   --@varN103,   
             '36-4049815', --@varN104,   
             @numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID  
   /******************* 1000 C - TPA / Broker Name *******************/  
   EXEC @num1000C = sp_834_InsertN1_1000C_TPABrokerName @intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,   
                 'TV',     --@varN101,   
                 'UNUMPROVIDENT CAMPUS', --@varN102,   
                 'FI',     --@varN103,   
                 '01-0278678',   --@varN104,   
                 @numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID  
   /************************ SE ************************/  
   EXEC sp_834_InsertSE @intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,   
         @varSE02 = @varStID,   
         @numIsaRecordID = @numIsaRecordID,   
         @numGsRecordID = @numGsRecordID,   
         @numStRecordID = @numStRecordID,   
         @numParentRecordID = @numStRecordID--@numGsRecordID  
    
   UPDATE DOINS  
   SET  StRecordID   = @numStRecordID,  
     ParentRecordID  = @numStRecordID  
   FROM DataOut834INS DOINS  
     INNER JOIN DataOutSingleBAFFEmployees EM  
      ON DOINS.mapJobsID = EM.mapJobsID  
      AND DOINS.PersonsMapperID = EM.PersonsMapperID  
   WHERE DOINS.mapJobsID = @intJobsID  
   AND  EM.LocationName = @varLocName  
     
  END  
    
  SET @intPass = @intPass + 1  
    
    END  
    FETCH NEXT FROM Csr INTO @varLocName  
      
END  
CLOSE Csr  
DEALLOCATE Csr  
  
  
/************************  
Update the RecordID's (ParentRecordID)  
************************/  
EXEC sp_834_Update_Linked_RecordID @intEmployersID,   
         @intJobsID,   
         8 --8 is the INS Loop  
  
/**** Call the same Update Linked - But Recurse will update the ST stuff only - ****/  
EXEC sp_834_Update_Linked_RecordID @intEmployersID,   
         @intJobsID,   
         8, --8 is the INS Loop,  
         1  
  
EXEC sp_834_UpdateCountForSE  @intEmployersID,   
         @intJobsID  
  
/****Update the GE Count *****/  
SELECT @intSTCount = COUNT(*)  
FROM DataOut834ST  
WHERE mapJobsID = @intJobsID  
AND  IncludeInFile = 1  
  
UPDATE DO  
SET  GE01_Number_Of_TS_Included = @intSTCount  
FROM DataOut834GE DO  
WHERE mapJobsID = @intJobsID  
   
  
--Archive the data in the Tables  
EXEC sp_br_Archive834DataOut  @intJobsID,  
         @intTestMode  
  
  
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
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')  
 RAISERROR(@varMessage, 16, 1)  
  
 RETURN  

go
dba.stagetodbo
go

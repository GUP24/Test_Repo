CREATE PROCEDURE [STAGE].sp_JobLogic_Standard_VB_Billing_SSN_Level
       (  
        @intClientID	  	as int,   
		@intJobID    		as int,
		@intSystemID		as int,
		@intJobRunLogID		as int,
		@intTestMode  		as int,  
		@intAuditMode  		as int,  
		@intTrackChanges	as int  
       )  
  
  
AS  
  
  
/******************************************************************  
Purpose : This Proc will perform JobLogic for standard VB Billing
		  change and overlay files at the SSN level
		  
		  See also sp_JobLogic_Standard_VB_Billing_Product_Level for
		  logic at the Product level		  
		   
Inputs  : mapClientID  
		  mapJobID  
		  mapSystemID  
		  mapJobRunLogID  
		  mapDirectionFlag  
    
Returns : None  
  
Authors : Jeremy Gannaway		06/28/2011
  
History	: 
  
Notes:  

	DECLARE @intClientID	  	int   
	DECLARE	@intJobID    		int
	DECLARE	@intSystemID		int
	DECLARE	@intJobRunLogID		int
	DECLARE	@intTestMode  		int
	DECLARE	@intAuditMode  		int
	DECLARE	@intTrackChanges	int

	SET	@intClientID	=	30000
	SET	@intJobID    	=	1611
	SET	@intSystemID	=	3
	SET	@intJobRunLogID	=	-1
	SET	@intTestMode  	=	1
	SET	@intAuditMode  	=	0
	SET	@intTrackChanges=	0

	EXEC sp_JobLogic_Standard_VB_Billing_SSN_Level	@intClientID, 
											@intJobID, 
											@intSystemID, 
											@intJobRunLogID, 
											@intTestMode, 
											@intAuditMode, 
											@intTrackChanges

*******************************************************************/  
  
DECLARE @intError			int  
DECLARE @varMessage			varchar(2000)  
DECLARE @varSPName			varchar(100)  
DECLARE @varLogMsg			varchar(255)
DECLARE @varDWGroupID		varchar(20)
DECLARE @varClientGroupID	varchar(20)
DECLARE	@vcRegValue			varchar(255)

SET  @varSPName = 'sp_JobLogic_Standard_VB_Billing'  

/*************************************************************************
 Move DW data to DataIOGeneric_1
*************************************************************************/ 
  
SET  @varLogMsg = 'Move DW data to DataIOGeneric_1'  
  
INSERT INTO DataIOGeneric_1  
	([mapJobID]            
	,[mapJobRunLogID]            
	,[mapDirectionFlag]            
	,[mapSystemID]            
	,[mapClientID]            
	,[mapRecordType]            
	,[mapActionCode]            
	,[mapErrorCode]            
	          
	,[KeyField1]            
	,[KeyField2]            
	,[KeyField3]            
	,[Field1]
	,[Field2]
	,[Field3]
	,[Field4]
	,[Field5]
	,[Field6]
	,[Field7]
	,[Field8]
	,[Field9]
	,[Field10]
	,[Field11]
	,[Field12]
	,[Field13]
	,[Field14]
	,[Field15]
	,[Field16]
	,[Field17]
	,[Field18]
	,[Field19]
	,[Field20]
	,[Field21]
	,[Field22]
	,[Field23]
	,[Field24]
	,[Field25])
SELECT  @intJobID									-- [mapJobID]      
	,@intJobRunLogID								-- [mapJobRunLogID]            
	,0												-- [mapDirectionFlag]            
	,@intSystemID									-- [mapSystemID]            
	,@intClientID									-- [mapClientID]            
	,NULL											-- [mapRecordType]            
	,NULL											-- [mapActionCode]            
	,NULL											-- [mapErrorCode]
	
	,PolicyID										-- KeyField1
	,SSN											-- KeyField2
	,ProductID										-- KeyField3
	,PolicyID
	,SSN
	,OwnerName
	,InsuredName
	,BillPremiumAmount
	,MonthlyPremiumAmount
	,AnnualPremiumAmount
	,FrequencyCode
	,BusinessLineCode
	,ProductID
	,StatusCode
	,PolicyIssueDate
	,PolicyEffectiveDate
	,GroupID
	,Division
	,PolicyRelationshipCode
	,OwnerAddress1
	,OwnerAddress2
	,OwnerAddress3
	,OwnerCity
	,OwnerJurisdictionCode
	,OwnerPostalCode
	,InsuredBirthDate
	,InsuredGender
	,CASE 
		WHEN ChangeCode IN ('A','A1','A2')				THEN 'A' -- Add
		WHEN ChangeCode IN ('T','D','W')				THEN 'D' -- Term
		WHEN ChangeCode IN ('P','L','I','BI','V','G')	THEN 'C' -- Change
		WHEN ChangeCode IN ('0')						THEN 'R' -- No Change
		ELSE ChangeCode
	END
FROM dwCoverage DW	
WHERE DW.ChangeCode NOT IN ('1','PI')
	AND DW.GroupID IN 
		(SELECT DISTINCT dwSrcGroupID
		 FROM mapDWEmployers E 
		 	INNER JOIN mapJobs J
		 		ON J.mapEmployersID = E.mapClientID
		 WHERE E.Active = 1
			AND J.mapJobsID = @intJobID)
		

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END					

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

/*************************************************************************
 Create Detail Records
*************************************************************************/ 
  
SET  @varLogMsg = 'Create Detail Records'  

INSERT INTO DataIOGeneric
	([mapJobID]            
	,[mapJobRunLogID]            
	,[mapDirectionFlag]            
	,[mapSystemID]            
	,[mapClientID]            
	,[mapRecordType]            
	,[mapActionCode]            
	,[mapErrorCode]            
	          
	,[KeyField1]            
	,[KeyField2]            
	,[KeyField3]            
	,[Field1]
	,[Field2]
	,[Field3]
	,[Field4]
	,[Field5]
	,[Field6]
	,[Field7]
	,[Field8]
	,[Field9]
	,[Field10]
	,[Field11]
	,[Field12]
	,[Field13])
SELECT DISTINCT [mapJobID]            
	,[mapJobRunLogID]            
	,[mapDirectionFlag]            
	,[mapSystemID]            
	,[mapClientID]            
	,'D'            
	,[mapActionCode]            
	,[mapErrorCode] 
	
	,D.Field2
	,D.Field2
	,D.Field2
	,'D'								--	Record Type
	,D.Field2							--	Employee ID 
	,REPLACE(D.Field3, ', ', ',')		--	Employee Name 
	,NULL								--	Deduction Amount
	,NULL								--	Transaction Code
	,NULL								--	Filler
	,NULL								--	Product Type
	,NULL								--	Filler
	,D.Field14							--	Group Identifier 
	,D.Field15							--	Division/Section Number
	,NULL								--	Filler
	,CONVERT(VARCHAR, GetDate(), 12)	--	Effective date of change
	,NULL								--	Filler
FROM DataIOGeneric_1 D
WHERE D.mapJobID = @intJobID
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR
  
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END     

/*************************************************************************
 Additional Detail Mapping - 1 - Transaction Code
*************************************************************************/ 
  
SET  @varLogMsg = 'Additional Detail Mapping - 1 - Transaction Code'  

SELECT DISTINCT KeyField2 as SSN, 0 as Change, 0 as [Add], 0 as Term, 0 as NoChange INTO #tmpCode
FROM DataIOGeneric_1
WHERE mapJobID = @intJobID

CREATE NONCLUSTERED INDEX IDX_t ON #tmpCode (SSN)

UPDATE t
SET Change = 1
FROM DataIOGeneric_1 D
	INNER JOIN #tmpCode t
		ON t.SSN = D.KeyField2
WHERE D.mapJobID = @intJobID
	AND D.Field25 = 'C'

UPDATE t
SET [Add] = 1
FROM DataIOGeneric_1 D
	INNER JOIN #tmpCode t
		ON t.SSN = D.KeyField2
WHERE D.mapJobID = @intJobID
	AND D.Field25 = 'A'

UPDATE t
SET Term = 1
FROM DataIOGeneric_1 D
	INNER JOIN #tmpCode t
		ON t.SSN = D.KeyField2
WHERE D.mapJobID = @intJobID
	AND D.Field25 = 'D'

UPDATE t
SET NoChange = 1
FROM DataIOGeneric_1 D
	INNER JOIN #tmpCode t
		ON t.SSN = D.KeyField2
WHERE D.mapJobID = @intJobID
	AND D.Field25 = 'R'
	
UPDATE D
SET D.Field5 = 
	CASE 
		WHEN Change = 0 AND [Add] = 0 AND Term = 0 THEN 'R'
		WHEN Change = 0 AND [Add] = 1 AND Term = 0 AND NoChange = 0 THEN 'A'
		WHEN Change = 0 AND [Add] = 0 AND Term = 1 AND NoChange = 0 THEN 'D'
		ELSE 'C'
	END
FROM DataIOGeneric D
	INNER JOIN #tmpCode t
		ON t.SSN = D.KeyField1
WHERE D.mapJobID = @intJobID

DROP TABLE #tmpCode

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END	   

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

/*************************************************************************
 Additional Detail Mapping - 2 - Deduction Amount
*************************************************************************/ 
  
SET  @varLogMsg = 'Additional Detail Mapping - 2 - Deduction Amount'  

UPDATE D
SET Field4 = 
		(SELECT ISNULL(SUM(Convert(Decimal(12,2), Field5)), 0.00)
		 FROM DataIOGeneric_1
		 WHERE mapJobID = @intJobID
			AND KeyField2 = D.KeyField2) -
		(SELECT ISNULL(SUM(Convert(Decimal(12,2), Field5)), 0.00)
		 FROM DataIOGeneric_1
		 WHERE mapJobID = @intJobID
			AND KeyField2 = D.KeyField2
			AND Field25 = 'D')
FROM DataIOGeneric D
WHERE D.mapJobID = @intJobID

UPDATE DataIOGeneric
SET Field4 = REPLACE(STR(REPLACE(Field4,'.',''), 6), ' ', '0')
WHERE mapJobID = @intJobID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END	   

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

/*************************************************************************
 Determine Change or Overlay File
*************************************************************************/ 
  
SET  @varLogMsg = 'Determine Change or Overlay File' 

EXEC sp_mapGetDBRegValue	@intClientID,   
							@intJobID,   
							'VBChangesOnly',  
							@vcRegValue OUTPUT  

IF(@vcRegValue = '1')		--Change File
BEGIN
	UPDATE DataIOGeneric
	SET mapErrorCode = 99
	WHERE mapJobID = @intJobID
		AND Field5 NOT IN ('A','C','D')
END
ELSE IF(@vcRegValue = '0')	--Overlay File
BEGIN
	UPDATE DataIOGeneric
	SET mapErrorCode = 99
	WHERE mapJobID = @intJobID
		AND Field5 NOT IN ('A','C','R')
END
ELSE
BEGIN
	SET @varLogMsg = 'Error - Expecting VBChangesOnly registry key to be defined as 1 (ChangeFile) or 0 (FullFile)'  
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
	RAISERROR(@varLogMsg, 16, 1)  
	RETURN  
END

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END	   

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

/*************************************************************************
 Create Trailer Record
*************************************************************************/ 
  
SET  @varLogMsg = 'Create Trailer Record'  

DECLARE @Records int            
                       
SELECT @Records = COUNT(*)            
FROM DataIOGeneric            
WHERE mapJobID = @intJobID            
	AND mapRecordType = 'D'
	AND mapErrorCode IS NULL
	AND mapDirectionFlag = 0           

DECLARE @Pkey varchar(30)            

SELECT @Pkey = convert(varchar, getdate(), 121)            
            
SELECT @Pkey = REPLACE(@Pkey, '-','')            
SELECT @Pkey = REPLACE(@Pkey, ' ','')            
SELECT @Pkey = REPLACE(@Pkey, ':','')            
SELECT @Pkey = REPLACE(@Pkey, '.','')     

INSERT INTO DataIOGeneric
	([mapJobID]            
	,[mapJobRunLogID]            
	,[mapDirectionFlag]            
	,[mapSystemID]            
	,[mapClientID]            
	,[mapRecordType]            
	,[mapActionCode]            
	,[mapErrorCode]            
	          
	,[KeyField1]            
	,[KeyField2]            
	,[KeyField3]            
	,[Field1]
	,[Field2]
	,[Field3]
	,[Field4]
	,[Field5])
SELECT @intJobID									-- [mapJobID]      
	,@intJobRunLogID								-- [mapJobRunLogID]            
	,0												-- [mapDirectionFlag]            
	,@intSystemID									-- [mapSystemID]            
	,@intClientID									-- [mapClientID]            
	,'T'											-- [mapRecordType]            
	,NULL											-- [mapActionCode]            
	,NULL											-- [mapErrorCode]
	
	,@Pkey											-- KeyField1
	,@Pkey											-- KeyField2
	,@Pkey											-- KeyField3
	,'T'
	,'999999999'
	,NULL
	,REPLACE(STR(@Records, 7), ' ', '0')
	,NULL


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END	   

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR
	
RETURN  
  
ERRORHANDLER:  
 --Get the SP Name  
SELECT @varSPName = OBJECT_NAME(@@PROCID)


  
 -- Store the Error Message in the var  
 SELECT @varMessage =   
  CASE @intError  
   WHEN 1 THEN 'Error - There was a problem inserting DataIOMemberCoverage records. '  
  END  
  
 --This will Raise the Error with the SP Name :: Error Message Set Above  
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')  
 RAISERROR(@varMessage, 16, 1)  
  
 RETURN  

go
dba.stagetodbo
go

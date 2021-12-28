CREATE PROCEDURE stage.sp_JobLogic_VB_Brock_Group_P01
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
Purpose : This Proc will perform JobLogic for the Brock Group P01
		   
Inputs  : mapClientID  
		  mapJobID  
		  mapSystemID  
		  mapJobRunLogID  
		  mapDirectionFlag  
    
Returns : None  
  
Authors : Jeremy Gannaway		06/30/2011
  
History	: 
  
Notes:  

	DECLARE @intClientID	  	int   
	DECLARE	@intJobID    		int
	DECLARE	@intSystemID		int
	DECLARE	@intJobRunLogID		int
	DECLARE	@intTestMode  		int
	DECLARE	@intAuditMode  		int
	DECLARE	@intTrackChanges	int

	SET	@intClientID	=	30001
	SET	@intJobID    	=	1613
	SET	@intSystemID	=	3
	SET	@intJobRunLogID	=	-1
	SET	@intTestMode  	=	1
	SET	@intAuditMode  	=	0
	SET	@intTrackChanges=	0

	EXEC sp_JobLogic_VB_Brock_Group_P01		@intClientID, 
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

SET  @varSPName = 'sp_JobLogic_VB_Brock_Group_P01'  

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
	,[Field10])
SELECT DISTINCT [mapJobID]            
	,[mapJobRunLogID]            
	,[mapDirectionFlag]            
	,[mapSystemID]            
	,[mapClientID]            
	,'D'            
	,[mapActionCode]            
	,[mapErrorCode] 
	
	,D.Field1
	,D.Field2
	,D.Field2
	,D.Field15														--	Division
	,LTRIM(RIGHT(D.Field3, LEN(D.Field3) - CHARINDEX(',',D.Field3)))--	EmployeeName
	,D.Field2														--	SSN 
	,CASE															--	Product Name
		WHEN D.Field10 = 'GCI'	THEN 'CIL'
		WHEN D.Field10 = 'WL'	THEN 'LIF'
		WHEN D.Field10 = 'ACC'	THEN 'ACC'
	 END
	,D.Field1														--	Policy
	,CASE															--	Payroll Freq
		WHEN D.Field8 = 'WEEK'		THEN '07'
		WHEN D.Field8 = 'BIWKY'		THEN '14'
		WHEN D.Field8 = 'SEMIMONTH' THEN '15'
		WHEN D.Field8 = 'MONTH'		THEN '01'
	 END
	,CASE															--	Bill Premium
		WHEN D.Field25 = 'D' THEN '0000.00'
		ELSE RTRIM(REPLICATE('0', 7 - LEN(D.Field5)) + D.Field5)
	END
	,CASE															--	Change Code
		WHEN D.Field25 = 'R' THEN ' '
		ELSE D.Field25
	 END		
	,CONVERT(VARCHAR, GetDate(), 101)								--	Change File Date 
	,NULL															--	Amt WL Coverage
FROM DataIOGeneric_1 D
WHERE D.mapJobID = @intJobID
	AND D.Field25 IN ('D','C','R')
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR
  
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END     

/*************************************************************************
 Additional Detail Mapping - 1 - Owner Name
*************************************************************************/ 
  
SET  @varLogMsg = 'Additional Detail Mapping - 1 - Owner Name'  

UPDATE D
SET Field2 = CASE
			  WHEN LEN(Field2) > 15 THEN LEFT(Field2, 15) 
			  ELSE Field2 + REPLICATE(' ', 15 - LEN(Field2)) 
			 END
FROM DataIOGeneric D
WHERE mapJobID = @intJobID
	
UPDATE D
SET Field2 = D.Field2 + REPLACE(D1.Field3, RTRIM(', ' + D.Field2), '') + REPLICATE(' ', 15)
FROM DataIOGeneric D
	INNER JOIN DataIOGeneric_1 D1
		ON D.mapJobID = D1.mapJobID
		AND D.KeyField1 = D1.KeyField1
WHERE D.mapJobID = @intJobID

UPDATE D
SET Field2 = LEFT(Field2, 30)
FROM DataIOGeneric D
WHERE mapJobID = @intJobID	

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
CREATE PROCEDURE stage.sp_DataIO_Move_DW_to_DataIO_JacksonHealth_V01
       (  
        @intClientID  int,  
        @intJobID    int,  
        @intSystemID  int,  
        @intDirectionFlag int  
       )  
AS  
  
/*************************************************************************  
Purpose :	This Proc will populate the DataIOVwbBilling table for the 
			Jackson Health V01
  
Table(s):	DataIOVwbBilling		
   			 
Inputs  :   mapClientID  
			mapJobID  
			mapSystemID  
			mapDirectionFlag  
    
Returns :   None  
  
Authors :	Jeremy Gannaway		01/09/2012  
  
History:    

Notes:  

DECLARE @intClientID		int
DECLARE @intJobID			int
DECLARE @intSystemID		int
DECLARE @intDirectionFlag	int

SET @intClientID		= 50017
SET @intJobID			= 1818
SET @intSystemID		= 3
SET @intDirectionFlag	= 1

EXEC sp_DataIO_Move_DW_to_DataIO_JacksonHealth_V01	@intClientID, 
													@intJobID, 
													@intSystemID, 
													@intDirectionFlag

*************************************************************************/  
  
DECLARE @intError			int  
DECLARE @varMessage			varchar(2000)  
DECLARE @varSPName			varchar(100)  
DECLARE @varLogMsg			varchar(255)

DECLARE	@intJobRunLogID		int
DECLARE	@vcRegValue			varchar(255)

/************************************************************************* 
  Get JobRunLogID
*************************************************************************/

SET  @varSPName = 'sp_DataIO_Move_DW_to_DataIO_JacksonHealth_V01'  

EXEC	sp_mapGetDBRegValue @intClientID, 
							@intJobID, 
							'CurrentJobRunLogID',
							@vcRegValue OUTPUT
							
SET		@intJobRunLogID	= @vcRegValue
SET		@vcRegValue = NULL

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END 

/*************************************************************************   
  Insert Unique Values at SSN -> Product Level  
*************************************************************************/   
    
SET  @varLogMsg = 'Insert Unique Values at SSN -> Product Level'   

INSERT INTO DataIOVwbBilling (   
	 mapJobID  
	,mapJobRunLogID  
	,mapDirectionFlag  
	,mapSystemID  
	,mapClientID  
	,mapRecordType  
	,mapActionCode  
	,mapErrorCode   
	,GroupID
	,SSN  
	,OwnerFirstName 
	,OwnerLastName
	,BillDivisionEmployeeIdentifer)
SELECT DISTINCT
	 @intJobID
	,@intJobRunLogID      
	,@intDirectionFlag      
	,@intSystemID       
	,@intClientID         
	,NULL            
	,NULL            
	,0   
	,GroupID         
	,SSN           
	,CASE
		WHEN RTRIM(DW.OwnerName) = '' THEN ''  
		ELSE LTRIM(RIGHT(DW.OwnerName, LEN(DW.OwnerName) - CHARINDEX(',',DW.OwnerName)))  
	 END
	,CASE                  
		WHEN RTRIM(DW.OwnerName) = '' THEN ''  
		ELSE RTRIM(REPLACE(DW.OwnerName, RTRIM(', ' + LTRIM(RIGHT(DW.OwnerName, LEN(DW.OwnerName) - CHARINDEX(',',DW.OwnerName)))), ''))  
	 END
	,(	SELECT TOP 1 BillDivisionEmployeeIdentifer 
		FROM dwCoverage 
		WHERE GroupID = DW.GroupID
			AND SSN = DW.SSN
			AND ProductID = DW.ProductID )
FROM dwCoverage DW   
	INNER JOIN mapDWEmployers E
		ON E.dwSrcGroupID = DW.GroupID
		AND E.mapClientID = @intClientID
	INNER JOIN mapDWProducts P
		ON P.BenefitID = DW.ProductID
		AND P.mapJobID = @intJobID

UPDATE VWB
SET BillDivisionSectionCode = DW.BillDivisionSectionCode,
	Division = DW.Division,
	AssigningSourceSystemCode = DW.AssigningSourceSystemCode
FROM DataIOVWBBilling VWB
	INNER JOIN dwCoverage DW   
		ON VWB.GroupID = DW.GroupID
		AND VWB.SSN = DW.SSN
WHERE VWB.mapJobID = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END 

/*************************************************************************  
 Determine Change Code At SSN Level
*************************************************************************/   
    
SET  @varLogMsg = 'Determine Change Code At SSN Level'   

SELECT DISTINCT SSN, GroupID, 0 as Change, 0 as [Add], 0 as Term, 0 as NoChange INTO #tmpCode
FROM DataIOVWBBilling
WHERE mapJobID = @intJobID

CREATE NONCLUSTERED INDEX IDX_t ON #tmpCode (SSN, GroupID)

UPDATE t
SET Change = CASE WHEN ChangeCode IN ('P','L','I','BI','V','G')	THEN 1 ELSE 0 END
FROM dwCoverage D
	INNER JOIN #tmpCode t
		ON D.SSN = t.SSN
		AND D.GroupID = t.GroupID
		
UPDATE t
SET [Add] = CASE WHEN ChangeCode IN ('A','A1','A2')	THEN 1 ELSE 0 END
FROM dwCoverage D
	INNER JOIN #tmpCode t
		ON D.SSN = t.SSN
		AND D.GroupID = t.GroupID

UPDATE t
SET Term = CASE WHEN ChangeCode IN ('T','D','W') THEN 1 ELSE 0 END
FROM dwCoverage D
	INNER JOIN #tmpCode t
		ON D.SSN = t.SSN
		AND D.GroupID = t.GroupID
		
UPDATE t
SET NoChange = CASE WHEN ChangeCode IN ('0') THEN 1 ELSE 0 END
FROM dwCoverage D
	INNER JOIN #tmpCode t
		ON D.SSN = t.SSN
		AND D.GroupID = t.GroupID
		
UPDATE VWB
SET ChangeCode = CASE 
		WHEN Change = 0 AND [Add] = 0 AND Term = 0 THEN '0'
		WHEN Change = 0 AND [Add] = 1 AND Term = 0 AND NoChange = 0 THEN 'A'
		WHEN Change = 0 AND [Add] = 0 AND Term = 1 AND NoChange = 0 THEN 'D'
		ELSE 'C'
	END
FROM DataIOVWBBilling VWB
	INNER JOIN #tmpCode t
		ON t.SSN = VWB.SSN
WHERE VWB.mapJobId = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END
 
/*************************************************************************  
 Calculate Total Premium 
*************************************************************************/   
    
SET  @varLogMsg = 'Calculate Total Premium '   

--Add Active Premium
UPDATE VWB  
SET TotalBillPremiumAmount = APREM.BillPremiumAmount,
	TotalMonthlyPremiumAmount = APREM.MonthlyPremiumAmount,
	TotalAnnualPremiumAmount = APREM.AnnualPremiumAmount
FROM DataIOVWBBilling VWB
	INNER JOIN 
		(	SELECT SSN,
				   ISNULL(SUM(Convert(Decimal(12,2), BillPremiumAmount)), 0.00) as BillPremiumAmount,
				   ISNULL(SUM(Convert(Decimal(12,2), MonthlyPremiumAmount)), 0.00) as MonthlyPremiumAmount,
				   ISNULL(SUM(Convert(Decimal(12,2), AnnualPremiumAmount)), 0.00) as AnnualPremiumAmount
			FROM dwCoverage DW
				INNER JOIN mapDWEmployers DWE
					ON DW.GroupID = DWE.dwSrcGroupID
					AND DWE.mapClientID = @intClientID 
			WHERE ChangeCode NOT IN ('D','W','T','I','PI')
			GROUP BY SSN) APREM		
		ON APREM.SSN = VWB.SSN
WHERE VWB.mapJobID = @intJobID

IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END       
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   

/*************************************************************************  
 Update mapErrorCode 
*************************************************************************/   
    
SET  @varLogMsg = 'Update mapErrorCode'  

UPDATE VWB
SET mapErrorCode = CASE
					WHEN ChangeCode = '0' THEN 1
					ELSE 0
				   END
FROM DataIOVWBBilling VWB
WHERE VWB.mapJobID = @intJobID

IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END       
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 

RETURN  
  
ERRORHANDLER:  
 	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'
			ELSE 'General Error at ' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go

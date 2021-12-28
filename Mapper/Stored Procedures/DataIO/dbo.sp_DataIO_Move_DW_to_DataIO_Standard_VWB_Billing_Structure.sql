CREATE PROCEDURE stage.sp_DataIO_Move_DW_to_DataIO_Standard_VWB_Billing_Structure  
       (    
        @intClientID  int,    
        @intJobID    int,    
        @intSystemID  int,    
        @intDirectionFlag int    
       )    
    
    
AS    
    
    
/******************************************************************    
Purpose :	This Proc will populate the DataIOVwbBilling table using  
			standard logic     
    
Table(s):	DataIOVwbBilling    
         
Inputs	:	mapClientID    
			mapJobID
			mapSystemID
			mapDirectionFlag
      
Returns :   None    
    
Authors	:	Ben Knox  11/1/2011   
    
History:      
  
Notes:    
  
DECLARE @intClientID  int  
DECLARE @intJobID   int  
DECLARE @intSystemID  int  
DECLARE @intDirectionFlag int  
  
SET @intClientID  = 30002  
SET @intJobID   = 1614  
SET @intSystemID  = 3  
SET @intDirectionFlag = 1  
  
EXEC sp_DataIO_Move_DW_to_DataIO_Standard_VWB_Billing_Structure @intClientID,   
                @intJobID,   
                @intSystemID,   
                @intDirectionFlag  
  
*******************************************************************/    
    
DECLARE @intError      int    
DECLARE @varMessage   varchar(2000)    
DECLARE @varSPName   varchar(100)    
DECLARE @varLogMsg   varchar(255)  
DECLARE @intJobRunLogID    int  
DECLARE @vcRegValue   varchar(255)  
--DECLARE @varDWGroupID  varchar(20)  
DECLARE @varClientGroupID varchar(20)  
DECLARE @varVWBSQL         varchar(8000)  
DECLARE @varPremimumSQL    varchar(8000)  
DECLARE @varProductID      varchar(255)  
DECLARE @recordPosition    int  
DECLARE @sourceRecordPosition int  
DECLARE @recordCount       int  
DECLARE @sourceGroupCount  int  
DECLARE @uniqueCDrecordPosition    int  
DECLARE @uniqueCDrecordCount       int  
DECLARE @policyChangeCode       varchar(2)  
DECLARE @varRecordGroupings  varchar(255)  
DECLARE @varExcludeAdds   varchar(255)  
DECLARE @varChangesOnly   varchar(255)  
  
/*************************************************************************  
Check for any Product IDs setup  
*************************************************************************/  
SELECT TOP 1 @varProductID = dwProductID FROM mapDWProducts   
WHERE mapClientID = @intClientID  
	AND mapJobID = @intJobID  
  
/******************************************************************  
  Get JobRunLogID  
*******************************************************************/  
  
SET  @varSPName = 'sp_DataIO_Move_DW_to_DataIO_Standard_VWB_Billing'    
  
EXEC sp_mapGetDBRegValue @intClientID,   
       @intJobID,   
       'CurrentJobRunLogID',  
       @vcRegValue OUTPUT  
         
SET  @intJobRunLogID = @vcRegValue  
SET  @vcRegValue = NULL  
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
  
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END  
   
 /******************************************************************  
  Get Changes Only  
*******************************************************************/  
  
SET  @varSPName = 'sp_DataIO_Move_DW_to_DataIO_Standard_VWB_Billing'    
  
EXEC sp_mapGetDBRegValue @intClientID,   
       @intJobID,   
       'VBChangesOnly',  
       @vcRegValue OUTPUT  
         
SET  @varChangesOnly = @vcRegValue  
SET  @vcRegValue = NULL  
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
  
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END  
   
 /******************************************************************  
  Get Get Record Groupings  
*******************************************************************/  
  
SET  @varSPName = 'sp_DataIO_Move_DW_to_DataIO_Standard_VWB_Billing'    
  
EXEC sp_mapGetDBRegValue @intClientID,   
       @intJobID,   
       'VWBRecordGroupings',  
       @vcRegValue OUTPUT  
         
SET  @varRecordGroupings = @vcRegValue  
SET  @vcRegValue = NULL  
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
  
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END  
   
/******************************************************************  
  Determine if we are to exclude adds  
*******************************************************************/  
  
SET  @varSPName = 'sp_DataIO_Move_DW_to_DataIO_Standard_VWB_Billing'    
  
EXEC sp_mapGetDBRegValue @intClientID,   
       @intJobID,   
       'VBExcludeAdds',  
       @vcRegValue OUTPUT  
         
SET  @varExcludeAdds = @vcRegValue  
SET  @vcRegValue = NULL  
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
  
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END  
   
/*************************************************************************  
 Get dwSrcGroupID and ClientGroupID  
*************************************************************************/  
  
SET  @varLogMsg = 'Get dwSrcGroupID and ClientGroupID'   
  
CREATE TABLE #tmpSourceIDs (SourceID varchar(255))  
INSERT INTO #tmpSourceIDs  
SELECT dwSrcGroupID FROM mapDWEmployers  
WHERE mapClientID = @intClientID  

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  

IF @@ERROR != 0   
 BEGIN  
  SET  @intError = 1  
  GOTO  ERRORHANDLER  
 END   
  
/*************************************************************************  
 Convert BenefitID  
*************************************************************************/   
  
SET  @varLogMsg = 'Convert DW ProductID'    
  
UPDATE DW  
SET ProductID = PROD.BenefitID  
FROM dwCoverage DW  
	INNER JOIN mapDWProducts PROD  
		ON PROD.mapClientID = @intClientID  
		AND PROD.mapJobID = @intJobID  
		AND PROD.dwProductID = DW.ProductID  
WHERE DW.GroupID in (SELECT SourceID FROM #tmpSourceIDs)  

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
    
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END
   
/*************************************************************************  
 Get Product IDS  
*************************************************************************/  
  
SET  @varLogMsg = 'Get Product IDs'   
  
CREATE TABLE #tmpProductIDs (ProductID varchar(255), BenefitID varchar(255))  
INSERT INTO #tmpProductIDs  
SELECT dwProductID, BenefitID FROM mapDWProducts  
WHERE mapClientID = @intClientID  

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  

IF @@ERROR != 0   
 BEGIN  
  SET  @intError = 1  
  GOTO  ERRORHANDLER  
 END
   
/*************************************************************************  
 Convert ChangeCode  
*************************************************************************/   

SET  @varLogMsg = 'Convert DW ChangeCode'   
UPDATE DW  
SET ChangeCode =   
	CASE                  
		WHEN ChangeCode IN ('A')    THEN 'A'   
		WHEN ChangeCode IN ('T','D','W')    THEN 'D'  
		WHEN ChangeCode IN ('P','L','I','BI','V','G') THEN 'C'  
		WHEN ChangeCode IN ('0') THEN '0'  
	END  
FROM dwCoverage DW 
WHERE DW.GroupID in (SELECT SourceID FROM #tmpSourceIDs)  
  
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END       
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
  
SET @varPremimumSQL = 'UPDATE VWB  
 SET TotalBillPremiumAmount =  
   (SELECT SUM(Convert(Decimal(12,2), BillPremiumAmount))  
    FROM dwCoverage  
    WHERE GroupID in (SELECT SourceID FROM #tmpSourceIDs)   
    AND SSN = VWB.SSN  
    AND ProductID = VWB.ProductID) -  
   (SELECT ISNULL(SUM(Convert(Decimal(12,2), BillPremiumAmount)), 0.00)  
    FROM dwCoverage  
    WHERE GroupID in (SELECT SourceID FROM #tmpSourceIDs)  
    AND SSN = VWB.SSN  
    AND ProductID = VWB.ProductID  
    AND ChangeCode IN (''D'',''T'',''W'')),  
  TotalMonthlyPremiumAmount =   
   (SELECT SUM(Convert(Decimal(12,2), MonthlyPremiumAmount))  
    FROM dwCoverage  
    WHERE GroupID in (SELECT SourceID FROM #tmpSourceIDs)  
    AND SSN = VWB.SSN  
    AND ProductID = VWB.ProductID) -  
   (SELECT ISNULL(SUM(Convert(Decimal(12,2), MonthlyPremiumAmount)), 0.00)  
    FROM dwCoverage  
    WHERE GroupID in (SELECT SourceID FROM #tmpSourceIDs)  
    AND SSN = VWB.SSN  
    AND ProductID = VWB.ProductID  
    AND ChangeCode IN (''D'',''T'',''W'')),  
  TotalAnnualPremiumAmount =   
   (SELECT SUM(Convert(Decimal(12,2), AnnualPremiumAmount))  
    FROM dwCoverage  
    WHERE GroupID in (SELECT SourceID FROM #tmpSourceIDs)  
    AND SSN = VWB.SSN  
    AND ProductID = VWB.ProductID) -  
   (SELECT ISNULL(SUM(Convert(Decimal(12,2), AnnualPremiumAmount)), 0.00)  
    FROM dwCoverage  
    WHERE GroupID in (SELECT SourceID FROM #tmpSourceIDs)  
    AND SSN = VWB.SSN  
    AND ProductID = VWB.ProductID  
    AND ChangeCode IN (''D'',''T'',''W''))  
 FROM DataIOVWBBilling as VWB  
 WHERE VWB.mapClientID =' + CAST(@intClientID as varchar(255)) +  
  ' AND VWB.mapJobID =' + CAST(@intJobID as varchar(255))  
  
IF(@varRecordGroupings is null)  
BEGIN  
	/*************************************************************************  
	 Get unique SSNs and ProductIDs and cut a row into DataIOVWBBilling using  
	 the first row that is matched.  Standard files do not use unique information  
	 between rows, so the standard rows (owner name, policy number...etc) do not 
	 matter.  The premimums are calculated, so values do not matter.  We then get 
	 all the unique change codes associated with the SSN and Product.  If all 
	 change Codes are 'D', 'T', or 'W' then we mark as a D.  If all change codes 
	 are 'A' then we mark as A.  Otherwise it is a 'C'.  
	*************************************************************************/  
	CREATE TABLE #tmpDWCoverageTable 
	(
		[RecordPosition] int identity(1,1),  
		[SSN] [nvarchar](20) ,  
		[ProductID] [nvarchar](6)
	)  
	  
	INSERT INTO #tmpDWCoverageTable 
	SELECT DISTINCT ssn, productid 
	FROM dwcoverage 
	WHERE groupid IN (SELECT SourceID FROM #tmpSourceIDs) 
		AND changecode IN ('A', 'D', 'C', '0') 
		AND productid IN (SELECT BenefitID FROM #tmpProductIDs)  
	  
	SELECT @recordCount = COUNT(*), @recordPosition = 1 
	FROM #tmpDWCoverageTable  
	  
	WHILE(@recordPosition <= @recordCount)  
	BEGIN  
		INSERT INTO DataIOVwbBilling (   
			mapJobID  
			,mapJobRunLogID  
			,mapDirectionFlag  
			,mapSystemID  
			,mapClientID  
			,mapRecordType  
			,mapActionCode  
			,mapErrorCode   
			,PolicyID  
			,SSN  
			,OwnerFirstName  
			,OwnerLastName  
			,InsuredFirstName  
			,InsuredLastName  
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
			,ChangeCode  
			,AssigningSourceSystemCode  
			,BillDivisionSectionCode  
			,PolicyBenefitAmount  
			,CTRIndicator  
			,CTRBenefitAmount  
			,SpouseIndicator  
			,SpouseBenefitAmount  
			,PremiumCollectionCode  
			,OriginalSourcePolicyID  
			,OrignalAssigningSourceSystemCode  
			,OriginalSourceDivisionID  
			,ConversionIndicator  
			,BillDivisionEmployeeIdentifer  
			,ChangeTypeCode  
			,OrginalSourceGroupID)  
		SELECT TOP 1 CAST(@intJobID as varchar(255))       
			,CAST(@intJobRunLogID as varchar(255))      
			,CAST(@intDirectionFlag as varchar(255))      
			,CAST(@intSystemID as varchar(255))       
			,CAST(@intClientID as varchar(255))         
			,NULL            
			,NULL            
			,0            
			,PolicyID  
			,SSN  
			,CASE            
				WHEN RTRIM(OwnerName) = '' THEN ''  
				ELSE LTRIM(RIGHT(OwnerName, LEN(OwnerName) - CHARINDEX(',',OwnerName)))  
			END  
			,CASE                  
				WHEN RTRIM(OwnerName) = '' THEN ''  
				ELSE RTRIM(REPLACE(OwnerName, RTRIM(', ' + LTRIM(RIGHT(OwnerName, LEN(OwnerName) - CHARINDEX(',',OwnerName)))), ''))  
			END  
			,CASE                  
				WHEN RTRIM(InsuredName) = '' THEN ''  
				ELSE LTRIM(RIGHT(InsuredName, LEN(InsuredName) - CHARINDEX(',',InsuredName)))  
			END  
			,CASE                  
				WHEN RTRIM(InsuredName) = '' THEN ''  
				ELSE RTRIM(REPLACE(InsuredName, RTRIM(', ' + LTRIM(RIGHT(InsuredName, LEN(InsuredName) - CHARINDEX(',',InsuredName)))), ''))  
			END  
			,CASE  
				WHEN ChangeCode IN ('T','D','W') THEN '0.00'  
				ELSE BillPremiumAmount  
			END              
			,CASE  
				WHEN ChangeCode IN ('T','D','W') THEN '0.00'  
				ELSE MonthlyPremiumAmount    
			END           
			,CASE  
				WHEN ChangeCode IN ('T','D','W') THEN '0.00'  
				ELSE AnnualPremiumAmount   
			END             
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
			,ChangeCode  
			,AssigningSourceSystemCode        
			,BillDivisionSectionCode        
			,PolicyBenefitAmount          
			,CTRIndicator            
			,CTRBenefitAmount           
			,SpouseIndicator           
			,SpouseBenefitAmount          
			,PremiumCollectionCode         
			,OriginalSourcePolicyID         
			,OrignalAssigningSourceSystemCode     
			,OriginalSourceDivisionID        
			,ConversionIndicator          
			,CASE  
				WHEN BillDivisionEmployeeIdentifer is null THEN ''  
				ELSE BillDivisionEmployeeIdentifer  
			END     
			,ChangeTypeCode           
			,OrginalSourceGroupID         
		FROM dwCoverage DW   
		WHERE DW.GroupID in (SELECT SourceID FROM #tmpSourceIDs)  
			AND DW.SSN = (SELECT SSN FROM #tmpDWCoverageTable WHERE RecordPosition = @recordPosition)  
			AND DW.ProductID = (SELECT ProductID FROM #tmpDWCoverageTable WHERE RecordPosition = @recordPosition)  
	   
		CREATE TABLE #tmpDWCoverageUniqueChangeCode 
		(
			[RecordPosition] int identity(1,1),  
			[ChangeCode] [nvarchar](20)
		)  
	  
		INSERT INTO #tmpDWCoverageUniqueChangeCode 
		SELECT DISTINCT changecode 
		FROM dwcoverage 
		WHERE groupid IN (SELECT SourceID FROM #tmpSourceIDs)
			AND productid IN (SELECT BenefitID FROM #tmpProductIDs)  
			AND ProductID = (SELECT ProductID FROM #tmpDWCoverageTable WHERE RecordPosition = @recordPosition)  
			AND SSN = ( SELECT SSN FROM #tmpDWCoverageTable WHERE RecordPosition = @recordPosition)

		SELECT @uniqueCDrecordCount = COUNT(*), @uniqueCDrecordPosition = 1 
		FROM #tmpDWCoverageUniqueChangeCode
	      
		IF(@uniqueCDrecordCount > 1)  
		BEGIN  
			SET @policyChangeCode = 'C'  
		END  
		ELSE  
		BEGIN  
			SELECT @policyChangeCode = ChangeCode 
			FROM #tmpDWCoverageUniqueChangeCode 
			WHERE RecordPosition = @uniqueCDrecordPosition  
		END  
		
		DROP TABLE #tmpDWCoverageUniqueChangeCode  
	  
		UPDATE dataiovwbbilling 
		SET changecode = @policyChangeCode 
		WHERE SSN = (SELECT SSN FROM #tmpDWCoverageTable WHERE RecordPosition = @recordPosition)  
			AND ProductID = (SELECT ProductID FROM #tmpDWCoverageTable WHERE RecordPosition = @recordPosition)  
	     
		SET @recordPosition = @recordPosition + 1  
	END  
  
	DROP TABLE #tmpDWCoverageTable  
END  
ELSE  
BEGIN  
	IF(@varRecordGroupings = 'Policy')  
	BEGIN  
	/*************************************************************************  
		Move DW data into the DataIOVWBBilling table  
	*************************************************************************/        
	SET  @varLogMsg = 'Move DW data into the DataIOMemberCoverage table (Changes Only)'    
     
	INSERT INTO DataIOVwbBilling (   
		mapJobID  
		,mapJobRunLogID  
		,mapDirectionFlag  
		,mapSystemID  
		,mapClientID  
		,mapRecordType  
		,mapActionCode  
		,mapErrorCode   
		,PolicyID  
		,SSN  
		,OwnerFirstName  
		,OwnerLastName  
		,InsuredFirstName  
		,InsuredLastName  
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
		,ChangeCode  
		,AssigningSourceSystemCode  
		,BillDivisionSectionCode  
		,PolicyBenefitAmount  
		,CTRIndicator  
		,CTRBenefitAmount  
		,SpouseIndicator  
		,SpouseBenefitAmount  
		,PremiumCollectionCode  
		,OriginalSourcePolicyID  
		,OrignalAssigningSourceSystemCode  
		,OriginalSourceDivisionID  
		,ConversionIndicator  
		,BillDivisionEmployeeIdentifer  
		,ChangeTypeCode  
		,OrginalSourceGroupID)  
	SELECT CAST(@intJobID as varchar(255))       
		,CAST(@intJobRunLogID as varchar(255))      
		,CAST(@intDirectionFlag as varchar(255))      
		,CAST(@intSystemID as varchar(255))       
		,CAST(@intClientID as varchar(255))         
		,NULL            
		,NULL            
		,0            
		,SUBSTRING(PolicyID, 3, LEN(PolicyID) - 1)   
		,SSN  
		,CASE            
			WHEN RTRIM(OwnerName) = '' THEN ''  
			ELSE LTRIM(RIGHT(OwnerName, LEN(OwnerName) - CHARINDEX(',',OwnerName)))  
		END  
		,CASE                  
			WHEN RTRIM(OwnerName) = '' THEN ''  
			ELSE RTRIM(REPLACE(OwnerName, RTRIM(', ' + LTRIM(RIGHT(OwnerName, LEN(OwnerName) - CHARINDEX(',',OwnerName)))), ''))  
		END  
		,CASE                  
			WHEN RTRIM(InsuredName) = '' THEN ''  
			ELSE LTRIM(RIGHT(InsuredName, LEN(InsuredName) - CHARINDEX(',',InsuredName)))  
		END  
		,CASE                  
			WHEN RTRIM(InsuredName) = '' THEN ''  
			ELSE RTRIM(REPLACE(InsuredName, RTRIM(', ' + LTRIM(RIGHT(InsuredName, LEN(InsuredName) - CHARINDEX(',',InsuredName)))), ''))  
		END  
		,CASE  
			WHEN ChangeCode IN ('T','D','W') THEN '0.00'  
			ELSE BillPremiumAmount  
		END              
		,CASE  
			WHEN ChangeCode IN ('T','D','W') THEN '0.00'  
			ELSE MonthlyPremiumAmount    
		END           
		,CASE  
			WHEN ChangeCode IN ('T','D','W') THEN '0.00'  
			ELSE AnnualPremiumAmount   
		END             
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
		,ChangeCode  
		,AssigningSourceSystemCode        
		,BillDivisionSectionCode        
		,PolicyBenefitAmount          
		,CTRIndicator            
		,CTRBenefitAmount           
		,SpouseIndicator           
		,SpouseBenefitAmount          
		,PremiumCollectionCode         
		,OriginalSourcePolicyID         
		,OrignalAssigningSourceSystemCode     
		,OriginalSourceDivisionID        
		,ConversionIndicator          
		,CASE  
			WHEN BillDivisionEmployeeIdentifer is null THEN ''  
			ELSE BillDivisionEmployeeIdentifer  
		END  
		,ChangeTypeCode           
		,OrginalSourceGroupID         
		FROM dwCoverage DW   
		WHERE DW.GroupID in (SELECT SourceID FROM #tmpSourceIDs)  
			AND DW.ChangeCode IN ('A','D','C','0')  
			AND DW.ProductID IN (SELECT BenefitID FROM #tmpProductIDs)  
	END  
END  
	  
IF(@varExcludeAdds = 'Y')  
BEGIN  
	UPDATE DataIOVwbBilling 
	SET mapErrorCode = 1 
	WHERE ChangeCode = 'A'   
		AND GroupID in (SELECT SourceID FROM #tmpSourceIDs)  
		AND mapJobRunLogID = @intJobRunLogID  
END  
	  
IF(@varChangesOnly = '1')  
BEGIN  
	UPDATE DataIOVwbBilling 
	SET mapErrorCode = 1 
	WHERE ChangeCode = '0'   
		AND GroupID in (SELECT SourceID FROM #tmpSourceIDs)  
		AND mapJobRunLogID = @intJobRunLogID  
END  
ELSE  
BEGIN  
	UPDATE DataIOVwbBilling SET ChangeCode = 'A'   
	WHERE GroupID in (SELECT SourceID FROM #tmpSourceIDs)  
		AND mapJobRunLogID = @intJobRunLogID  
END  
	  
EXEC(@varPremimumSQL)  
	  
DROP TABLE #tmpProductIDs  
DROP TABLE #tmpSourceIDs  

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
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')  
   
 /*************************************************************************  
  Log Error and Conclude Job Logging to mapDataProcessorMonitor  
 *************************************************************************/  
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0  
   
   
 RAISERROR(@varMessage, 16, 1)  
  
 RETURN  

go
dba.stagetodbo
go

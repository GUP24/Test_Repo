CREATE PROCEDURE stage.sp_DataIO_Move_DW_to_DataIO_Standard_VWB_Billing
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
   			 
Inputs  :   mapClientID  
			mapJobID  
			mapSystemID  
			mapDirectionFlag  
    
Returns :   None  
  
Authors :	Jeremy Gannaway		07/22/2011  
  
History:    

Notes:  

DECLARE @intClientID		int
DECLARE @intJobID			int
DECLARE @intSystemID		int
DECLARE @intDirectionFlag	int

SET @intClientID		= 30002
SET @intJobID			= 1614
SET @intSystemID		= 3
SET @intDirectionFlag	= 1

EXEC sp_DataIO_Move_DW_to_DataIO_Standard_VWB_Billing	@intClientID, 
														@intJobID, 
														@intSystemID, 
														@intDirectionFlag

*******************************************************************/  
  
DECLARE @intError			int  
DECLARE @varMessage			varchar(2000)  
DECLARE @varSPName			varchar(100)  
DECLARE @varLogMsg			varchar(255)

DECLARE	@intJobRunLogID		int
DECLARE	@vcRegValue			varchar(255)

/******************************************************************
  Get JobRunLogID
*******************************************************************/

SET  @varSPName = 'sp_DataIO_Move_DW_to_DataIO_Standard_VWB_Billing'  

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

/******************************************************************  
   Move Data to DataIOVWBCoverage
*******************************************************************/  
   
SET @varLogMsg = 'Move Data to DataIOVWBCoverage'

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
SELECT @intJobID									-- [mapJobID]            
	,@intJobRunLogID								-- [mapJobRunLogID]            
	,@intDirectionFlag								-- [mapDirectionFlag]            
	,@intSystemID									-- [mapSystemID]            
	,@intClientID									-- [mapClientID]            
	,NULL											-- [mapRecordType]            
	,NULL											-- [mapActionCode]            
	,NULL											-- [mapErrorCode]
	,PolicyID
	,SSN
	,CASE																-- OwnerFirstName
		WHEN RTRIM(OwnerName) = '' THEN ''
		ELSE LTRIM(RIGHT(OwnerName, LEN(OwnerName) - CHARINDEX(',',OwnerName)))
	 END
	,CASE																-- OwnerLastName
		WHEN RTRIM(OwnerName) = '' THEN ''
		ELSE RTRIM(REPLACE(OwnerName, RTRIM(', ' + LTRIM(RIGHT(OwnerName, LEN(OwnerName) - CHARINDEX(',',OwnerName)))), ''))
	 END
	,CASE																-- InsuredFirstName
		WHEN RTRIM(InsuredName) = '' THEN ''
		ELSE LTRIM(RIGHT(InsuredName, LEN(InsuredName) - CHARINDEX(',',InsuredName)))
	 END
	,CASE																-- InsuredLastName
		WHEN RTRIM(InsuredName) = '' THEN ''
		ELSE RTRIM(REPLACE(InsuredName, RTRIM(', ' + LTRIM(RIGHT(InsuredName, LEN(InsuredName) - CHARINDEX(',',InsuredName)))), ''))
	 END
	,BillPremiumAmount													-- BillPremiumAmount
	,MonthlyPremiumAmount												-- MonthlyPremiumAmount
	,AnnualPremiumAmount												-- AnnualPremiumAmount
	,FrequencyCode														-- FrequencyCode
	,BusinessLineCode													-- BusinessLineCode
	,ProductID															-- ProductID
	,StatusCode															-- StatusCode
	,PolicyIssueDate													-- PolicyIssueDate
	,PolicyEffectiveDate												-- PolicyEffectiveDate
	,GroupID															-- GroupID
	,Division															-- Division
	,PolicyRelationshipCode												-- PolicyRelationshipCode
	,OwnerAddress1														-- OwnerAddress1
	,OwnerAddress2														-- OwnerAddress2
	,OwnerAddress3														-- OwnerAddress3
	,OwnerCity															-- OwnerCity
	,OwnerJurisdictionCode												-- OwnerJurisdictionCode
	,OwnerPostalCode													-- OwnerPostalCode
	,InsuredBirthDate													-- InsuredBirthDate
	,InsuredGender														-- InsuredGender
	,CASE																-- ChangeCode	 
		WHEN ChangeCode IN ('A','A1','A2')				THEN 'A' -- Add
		WHEN ChangeCode IN ('T','D','W')				THEN 'D' -- Term
		WHEN ChangeCode IN ('P','L','I','BI','V','G')	THEN 'C' -- Change
		WHEN ChangeCode IN ('0')						THEN 'R' -- No Change
		ELSE ChangeCode
	 END
	,AssigningSourceSystemCode											-- AssigningSourceSystemCode
	,BillDivisionSectionCode											-- BillDivisionSectionCode
	,PolicyBenefitAmount												-- PolicyBenefitAmount
	,CTRIndicator														-- CTRIndicator
	,CTRBenefitAmount													-- CTRBenefitAmount
	,SpouseIndicator													-- SpouseIndicator
	,SpouseBenefitAmount												-- SpouseBenefitAmount
	,PremiumCollectionCode												-- PremiumCollectionCode
	,OriginalSourcePolicyID												-- OriginalSourcePolicyID
	,OrignalAssigningSourceSystemCode									-- OrignalAssigningSourceSystemCode
	,OriginalSourceDivisionID											-- OriginalSourceDivisionID
	,ConversionIndicator												-- ConversionIndicator
	,BillDivisionEmployeeIdentifer										-- BillDivisionEmployeeIdentifer
	,ChangeTypeCode														-- ChangeTypeCode
	,OrginalSourceGroupID												-- OrginalSourceGroupID
FROM dwCoverage DW
WHERE DW.ChangeCode NOT IN ('1','PI')
	AND DW.GroupID IN 
	(SELECT DISTINCT dwSrcGroupID
		 FROM mapDWEmployers E 
		 	INNER JOIN mapJobs J
		 		ON J.mapEmployersID = E.mapClientID
		 WHERE E.Active = 1
			AND J.mapJobsID = @intJobID)

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	
  
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END     


/******************************************************************  
    
*******************************************************************/  
   
SET @varLogMsg = ' '
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	
  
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
	
GO


EXEC	dba.StageToDBO

GO
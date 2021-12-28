CREATE PROCEDURE stage.sp_DataIO_Move_VolDM_to_DataIO_Policy_Change_Geo_Cornell
(  
	@intClientID  int,  
	@intJobID    int,  
	@intSystemID  int,  
	@intDirectionFlag int  
)  

AS  

/******************************************************************  
Purpose :	This Proc will populate the DataIOCaseCustomizationChange 
			table using standard logic			
  
Table(s):	DataIOCaseCustomizationChange		
   			 
Inputs  :   mapClientID  
			mapJobID  
			mapSystemID  
			mapDirectionFlag  
    
Returns :   None  
  
Authors :	Larry Huse 2/9/16 - QC 205083 - Created new job as a copy from sp_DataIO_Move_VolDM_to_DataIO_Policy_Change.
			Updated Consolidate ChangeCode at SSN-Product Level logic to include ProductType as well.
  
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

EXEC sp_DataIO_Move_VolDM_to_DataIO_Policy_Change	@intClientID, 
													@intJobID, 
													@intSystemID, 
													@intDirectionFlag

*******************************************************************/  
  
DECLARE @intError			int
DECLARE	@intJobRunLogID		int
DECLARE @varMessage			varchar(2000)
DECLARE @varSPName			varchar(100)  
DECLARE @varLogMsg			varchar(255)
DECLARE @varChangeCodes		varchar(255)
DECLARE @varChangesOnly		varchar(255)
DECLARE @varGrouping		varchar(255)
DECLARE	@vcRegValue			varchar(255)
DECLARE @vcRetainTermPrem	varchar(255)
DECLARE @vcCustomProduct	varchar(255)
DECLARE @vcIncludeTerms		varchar(255)

SET  @varSPName = 'sp_DataIO_Move_VolDM_to_DataIO_Policy_Change'  

/******************************************************************
  Get Registry Key Values
*******************************************************************/

SET @varLogMsg = 'Get Registry Key Values'

EXEC	sp_mapGetDBRegValue @intClientID, 
							@intJobID, 
							'CurrentJobRunLogID',
							@vcRegValue OUTPUT
							
EXEC	sp_mapGetDBRegValue @intClientID, 
							@intJobID, 
							'VBChangeCodeNotIn',
							@varChangeCodes OUTPUT

EXEC	sp_mapGetDBRegValue @intClientID, 
							@intJobID, 
							'VBChangesOnly',
							@varChangesOnly OUTPUT
							
EXEC	sp_mapGetDBRegValue @intClientID, 
							@intJobID, 
							'VBGrouping',
							@varGrouping OUTPUT

EXEC	sp_mapGetDBRegValue @intClientID, 
							@intJobID, 
							'VBRetainTermPremium',
							@vcRetainTermPrem OUTPUT

EXEC	sp_mapGetDBRegValue @intClientID, 
							@intJobID, 
							'VBCustomProductConversion',
							@vcCustomProduct OUTPUT

EXEC	sp_mapGetDBRegValue @intClientID, 
							@intJobID, 
							'VBIncludeTermsOnFullFileFromChangeView',
							@vcIncludeTerms OUTPUT

SET		@intJobRunLogID	= @vcRegValue

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END 

/******************************************************************  
   Custom Product Conversion
*******************************************************************/  
IF(@vcCustomProduct = '1')
BEGIN

SET @varLogMsg = 'Custom Product Conversion'

EXEC sp_Conversion @intClientID, @intJobID, 'voldmCaseCustomizationChange'
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END 
 
END
/******************************************************************  
   Move Data to DataIOCaseCustomizationChange
*******************************************************************/  
   
SET @varLogMsg = 'Move Data to DataIOCaseCustomizationChange'

INSERT INTO DataIOCaseCustomizationChange (	
	 mapJobID
	,mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	
	,SourcePolicyID
	,ChangeTypeCode
	,TaxPayerID
	,EmployerAssignedEmployeeID
	,OwnerName
	,InsuredName
	,BillPremiumAmount
	,MonthlyPremiumAmount
	,AnnualPremiumAmount
	,BillFrequencyCode
	,BusinessLineCode
	,SourceProductID
	,PolicyChangeCode
	,AssigningSourceSystemCode
	,PolicyStatusCode
	,OriginalPolicyIssueDate
	,OriginalPolicyEffectiveDate
	,SourceGroupID
	,SourceDivisionID
	,BillDivisionSectionCode
	,PolicyRelationshipCode
	,PolicyBenefitAmount
	,ChilderTermRiderIndicator
	,ChilderTermBenefitAmount
	,SpouseIndicator
	,SpouseBenefitAmount
	,OwnerFirstLineAddress
	,OwnerSecondLineAddress
	,OwnerThirdLineAddress
	,OwnerCityName
	,OwnerJurisdictionCode
	,OwnerPostalCode
	,PremiumCollectionCode
	,InsuredBirthDate
	,InsuredGenderCode
	,OriginalSourcePolicyID
	,OriginalAssigningSourceSystemCode
	,OriginalSourceGroupID
	,OriginalSourceDivisionID
	,ConversionIndicator
)
SELECT @intJobID									-- [mapJobID]            
	,@intJobRunLogID								-- [mapJobRunLogID]            
	,@intDirectionFlag								-- [mapDirectionFlag]            
	,@intSystemID									-- [mapSystemID]            
	,@intClientID									-- [mapClientID]            
	,NULL											-- [mapRecordType]            
	,NULL											-- [mapActionCode]            
	,NULL											-- [mapErrorCode]
	
	,SourcePolicyID	
	,ChangeTypeCode	
	,TaxPayerID	
	,EmployerAssignedEmployeeID	
	,OwnerName	
	,InsuredName	
	,BillPremiumAmount	
	,MonthlyPremiumAmount	
	,AnnualPremiumAmount	
	,BillFrequencyCode	
	,BusinessLineCode	
	,SourceProductID	
	,PolicyChangeCode	
	,AssigningSourceSystemCode	
	,PolicyStatusCode	
	,OriginalPolicyIssueDate	
	,OriginalPolicyEffectiveDate	
	,SourceGroupID	
	,SourceDivisionID	
	,BillDivisionSectionCode	
	,PolicyRelationshipCode	
	,PolicyBenefitAmount	
	,ChilderTermRiderIndicator	
	,ChilderTermBenefitAmount	
	,SpouseIndicator	
	,SpouseBenefitAmount	
	,OwnerFirstLineAddress	
	,OwnerSecondLineAddress	
	,OwnerThirdLineAddress	
	,OwnerCityName	
	,OwnerJurisdictionCode	
	,OwnerPostalCode	
	,PremiumCollectionCode	
	,InsuredBirthDate	
	,InsuredGenderCode	
	,OriginalSourcePolicyID	
	,OriginalAssigningSourceSystemCode	
	,OriginalSourceGroupID	
	,OriginalSourceDivisionID	
	,ConversionIndicator	
FROM voldmCaseCustomizationChange V
	INNER JOIN mapJobVBGroup G
		ON V.mapJobID = G.mapJobID
		AND V.SourceGroupID = G.GroupID
	INNER JOIN mapJobVBProduct P
		ON V.mapJobID = P.mapJobID
		AND V.SourceProductID = P.ProductID
WHERE V.mapJobID = @intJobID
	AND G.Active = 1
	AND P.Active = 1	

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END 

/******************************************************************  
   Map ProductID
*******************************************************************/  
   
SET @varLogMsg = 'Map ProductID'	

UPDATE D
SET ProductID = P.ConversionValue
FROM DataIOCaseCustomizationChange D
	INNER JOIN mapJobVBProduct P
		ON D.mapJobID = P.mapJobID
		AND D.SourceProductID = P.ProductID
WHERE D.mapJobID = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	
  
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END

/******************************************************************  
   Break Up Names Into First and Last
*******************************************************************/  
   
SET @varLogMsg = 'Break Up Names Into First and Last'	

UPDATE D
SET OwnerFirstName = CASE
		WHEN RTRIM(mx.OwnerName) = '' THEN ''
		ELSE LTRIM(RIGHT(mx.OwnerName, LEN(mx.OwnerName) - CHARINDEX(',',mx.OwnerName)))
	END,
	OwnerLastName = CASE
		WHEN RTRIM(mx.OwnerName) = '' THEN ''
		ELSE RTRIM(REPLACE(mx.OwnerName, RTRIM(', ' + LTRIM(RIGHT(mx.OwnerName, LEN(mx.OwnerName) - CHARINDEX(',',mx.OwnerName)))), ''))
	END,
	InsuredFirstName = CASE
		WHEN RTRIM(mx.InsuredName) = '' THEN ''
		ELSE LTRIM(RIGHT(mx.InsuredName, LEN(mx.InsuredName) - CHARINDEX(',',mx.InsuredName)))
	END,
	InsuredLastName = CASE
		WHEN RTRIM(mx.InsuredName) = '' THEN ''
		ELSE RTRIM(REPLACE(mx.InsuredName, RTRIM(', ' + LTRIM(RIGHT(mx.InsuredName, LEN(mx.InsuredName) - CHARINDEX(',',mx.InsuredName)))), ''))
	END	
FROM DataIOCaseCustomizationChange D
	INNER JOIN (SELECT TaxPayerID, MAX(OwnerName) as OwnerName, MAX(InsuredName) as InsuredName
				FROM DataIOCaseCustomizationChange
				WHERE mapJobId = @intJobID
				GROUP BY TaxPayerID) mx
		ON D.TaxPayerID = mx.TaxPayerID
WHERE D.mapJobID = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	
  
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END

/******************************************************************  
   Map EmployeeID
   If there are multiple EmployerAssignedEmployeeIDs for one person, 
   we choose one and map it to the EmployeeID field so that there
   is only one EEID per person.
*******************************************************************/  
   
SET @varLogMsg = 'Map EmployeeID'	

SELECT DISTINCT TaxPayerID, REPLICATE(' ',20) as EEID INTO #tmpEEID
FROM DataIOCaseCustomizationChange
WHERE mapJobID = @intJobID

CREATE NONCLUSTERED INDEX IDX_t ON #tmpEEID (TaxPayerID)

UPDATE t
SET EEID = D.EmployerAssignedEmployeeID
FROM DataIOCaseCustomizationChange D
	INNER JOIN #tmpEEID t
		ON D.TaxPayerID = t.TaxPayerID
WHERE D.mapJobID = @intJobID
	AND D.EmployerAssignedEmployeeID =	(SELECT TOP 1 D2.EmployerAssignedEmployeeID
										 FROM DataIOCaseCustomizationChange D2
										 WHERE D2.mapJobID = @intJobID
											AND D2.TaxPayerID = D.TaxPayerID
											AND LTRIM(D2.EmployerAssignedEmployeeID) <> ''
										 ORDER BY
											CASE WHEN D2.EmployerAssignedEmployeeID = D2.TaxPayerID THEN 1 ELSE 0 END,
											D2.EmployerAssignedEmployeeID DESC)
											
UPDATE D
SET EmployeeID = t.EEID
FROM DataIOCaseCustomizationChange D
	INNER JOIN #tmpEEID t
		ON D.TaxPayerID = t.TaxPayerID
WHERE D.mapJobID = @intJobID	

DROP TABLE #tmpEEID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END 

/******************************************************************  
   Mark Change Codes to Exclude
*******************************************************************/  
   
SET @varLogMsg = 'Mark Change Codes to Exclude'

IF (@varChangeCodes IS NOT NULL)
BEGIN
	UPDATE D
	SET mapErrorCode = 99
	FROM DataIOCaseCustomizationChange D
		INNER JOIN (SELECT RTRIM(LTRIM(items)) as Codes 
					FROM split(@varChangeCodes,',')) C
			ON D.PolicyChangeCode = C.Codes
			AND D.mapJobID = @intJobID
END
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	
  
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END 

/******************************************************************  
   Map ChangeCode_PolicyLevel
*******************************************************************/  
   
SET @varLogMsg = 'Map ChangeCode_PolicyLevel'

UPDATE D
SET ChangeCode_PolicyLevel = 
	CASE
		WHEN PolicyChangeCode IN ('P','L','I','BI','V','G','PI')	THEN 'C' -- Change
		WHEN PolicyChangeCode IN ('A','A1','A2')					THEN 'A' -- Add
		WHEN PolicyChangeCode IN ('T','D','W')						THEN 'D' -- Term
		WHEN PolicyChangeCode IN ('0')								THEN '0' -- NoChange
		ELSE PolicyChangeCode
	END
FROM DataIOCaseCustomizationChange D
WHERE mapJobID = @intJobID
	AND mapErrorCode IS NULL
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	
  
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END     

/******************************************************************  
   Consolidate ChangeCode at SSN Level
*******************************************************************/  
   
SET @varLogMsg = 'Consolidate Change Code at SSN Level'

SELECT DISTINCT TaxPayerID, 0 as Change, 0 as [Add], 0 as Term, 0 as NoChange INTO #tmpCodeS
FROM DataIOCaseCustomizationChange
WHERE mapJobID = @intJobID
	AND mapErrorCode IS NULL

CREATE NONCLUSTERED INDEX IDX_t ON #tmpCodeS (TaxPayerID)

UPDATE t
SET Change = 1
FROM #tmpCodeS t
	INNER JOIN (SELECT DISTINCT TaxPayerID
				FROM DataIOCaseCustomizationChange
				WHERE mapJobID = @intJobID
					AND mapErrorCode IS NULL
					AND PolicyChangeCode IN ('P','L','I','BI','V','G','PI')) D
		ON D.TaxPayerID = t.TaxPayerID

UPDATE t
SET [Add] = 1
FROM #tmpCodeS t
	INNER JOIN (SELECT DISTINCT TaxPayerID
				FROM DataIOCaseCustomizationChange
				WHERE mapJobID = @intJobID
					AND mapErrorCode IS NULL
					AND PolicyChangeCode IN ('A','A1','A2')) D
		ON D.TaxPayerID = t.TaxPayerID

UPDATE t
SET Term = 1 
FROM #tmpCodeS t
	INNER JOIN (SELECT DISTINCT TaxPayerID
				FROM DataIOCaseCustomizationChange
				WHERE mapJobID = @intJobID
					AND mapErrorCode IS NULL
					AND PolicyChangeCode IN ('T','D','W')) D
		ON D.TaxPayerID = t.TaxPayerID

UPDATE t
SET NoChange = 1 
FROM #tmpCodeS t
	INNER JOIN (SELECT DISTINCT TaxPayerID
				FROM DataIOCaseCustomizationChange
				WHERE mapJobID = @intJobID
					AND mapErrorCode IS NULL
					AND PolicyChangeCode IN ('0')) D
		ON D.TaxPayerID = t.TaxPayerID

UPDATE D
SET ChangeCode_SSNLevel = CASE 
		WHEN Change = 0 AND [Add] = 0 AND Term = 0 THEN '0'
		WHEN Change = 0 AND [Add] = 1 AND Term = 0 AND NoChange = 0 THEN 'A'
		WHEN Change = 0 AND [Add] = 0 AND Term = 1 AND NoChange = 0 THEN 'D'
		ELSE 'C'
	END
FROM DataIOCaseCustomizationChange D
	INNER JOIN #tmpCodeS t
		ON D.TaxPayerID = t.TaxPayerID
WHERE D.mapJobID = @intJobID
	AND mapErrorCode IS NULL

DROP Table #tmpCodeS

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	
  
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END     

/******************************************************************  
   Consolidate ChangeCode at SSN-Product Level
*******************************************************************/  
   

/* QC 205083 - Updated Consolidate ChangeCode at SSN-Product Level logic to include ProductType as well. */


SET @varLogMsg = 'Consolidate Change Code at SSN-Product Level'

SELECT DISTINCT TaxPayerID, 
					ProductID, 
					CASE 
						WHEN D.OriginalSourceGroupID IN ('0007695202','0008843200') AND D.ProductID = 'ACC' 
							THEN 'UN110'  
						WHEN D.OriginalSourceGroupID IN ('0007695202','0008843200') AND D.ProductID = 'CRITIL' 
							THEN 'UN210'
						WHEN D.OriginalSourceGroupID IN ('0007695202','0008843200') AND D.ProductID = 'UL' 
							THEN 'UN310'
						WHEN D.OriginalSourceGroupID IN ('0007695202','0008843200') AND D.ProductID = 'WL' 
							THEN 'UN310'
						WHEN D.OriginalSourceGroupID IN ('41407') AND D.ProductID = 'ACC' 
							THEN 'UN100'
						WHEN D.OriginalSourceGroupID IN ('41407') AND D.ProductID = 'CRITIL' 
							THEN 'UN200'
						WHEN D.OriginalSourceGroupID IN ('41407') AND D.ProductID = 'UL' 
							THEN 'UN300'
						WHEN D.OriginalSourceGroupID IN ('41407') AND D.ProductID = 'WL' 
							THEN 'UN300'
						END as ProductType,
				0 as Change, 
				0 as [Add], 
				0 as Term, 
				0 as NoChange 
INTO #tmpCodeP
FROM DataIOCaseCustomizationChange D
WHERE mapJobID = @intJobID
	AND mapErrorCode IS NULL

CREATE NONCLUSTERED INDEX IDX_t ON #tmpCodeP (TaxPayerID, ProductID)

UPDATE t
SET Change = 1
FROM #tmpCodeP t
	INNER JOIN (SELECT DISTINCT TaxPayerID, 
							ProductID, 					
							CASE 
								WHEN D.OriginalSourceGroupID IN ('0007695202','0008843200') AND D.ProductID = 'ACC' 
									THEN 'UN110'  
								WHEN D.OriginalSourceGroupID IN ('0007695202','0008843200') AND D.ProductID = 'CRITIL' 
									THEN 'UN210'
								WHEN D.OriginalSourceGroupID IN ('0007695202','0008843200') AND D.ProductID = 'UL' 
									THEN 'UN310'
								WHEN D.OriginalSourceGroupID IN ('0007695202','0008843200') AND D.ProductID = 'WL' 
									THEN 'UN310'
								WHEN D.OriginalSourceGroupID IN ('41407') AND D.ProductID = 'ACC' 
									THEN 'UN100'
								WHEN D.OriginalSourceGroupID IN ('41407') AND D.ProductID = 'CRITIL' 
									THEN 'UN200'
								WHEN D.OriginalSourceGroupID IN ('41407') AND D.ProductID = 'UL' 
									THEN 'UN300'
								WHEN D.OriginalSourceGroupID IN ('41407') AND D.ProductID = 'WL' 
									THEN 'UN300'
								END as ProductType

				FROM DataIOCaseCustomizationChange D
				WHERE mapJobID = @intJobID
					AND mapErrorCode IS NULL
					AND PolicyChangeCode IN ('P','L','I','BI','V','G','PI')) D
		ON D.TaxPayerID = t.TaxPayerID
		AND D.ProductID = t.ProductID
		and D.ProductType = t.ProductType

UPDATE t
SET [Add] = 1
FROM #tmpCodeP t
	INNER JOIN (SELECT DISTINCT TaxPayerID, 
							ProductID, 					
							CASE 
								WHEN D.OriginalSourceGroupID IN ('0007695202','0008843200') AND D.ProductID = 'ACC' 
									THEN 'UN110'  
								WHEN D.OriginalSourceGroupID IN ('0007695202','0008843200') AND D.ProductID = 'CRITIL' 
									THEN 'UN210'
								WHEN D.OriginalSourceGroupID IN ('0007695202','0008843200') AND D.ProductID = 'UL' 
									THEN 'UN310'
								WHEN D.OriginalSourceGroupID IN ('0007695202','0008843200') AND D.ProductID = 'WL' 
									THEN 'UN310'
								WHEN D.OriginalSourceGroupID IN ('41407') AND D.ProductID = 'ACC' 
									THEN 'UN100'
								WHEN D.OriginalSourceGroupID IN ('41407') AND D.ProductID = 'CRITIL' 
									THEN 'UN200'
								WHEN D.OriginalSourceGroupID IN ('41407') AND D.ProductID = 'UL' 
									THEN 'UN300'
								WHEN D.OriginalSourceGroupID IN ('41407') AND D.ProductID = 'WL' 
									THEN 'UN300'
								END as ProductType
				FROM DataIOCaseCustomizationChange D
				WHERE mapJobID = @intJobID
					AND mapErrorCode IS NULL
					AND PolicyChangeCode IN ('A','A1','A2')) D
		ON D.TaxPayerID = t.TaxPayerID
		AND D.ProductID = t.ProductID
		and D.ProductType = t.ProductType

UPDATE t
SET Term = 1 
FROM #tmpCodeP t
	INNER JOIN (SELECT DISTINCT TaxPayerID, 
							ProductID, 					
							CASE 
								WHEN D.OriginalSourceGroupID IN ('0007695202','0008843200') AND D.ProductID = 'ACC' 
									THEN 'UN110'  
								WHEN D.OriginalSourceGroupID IN ('0007695202','0008843200') AND D.ProductID = 'CRITIL' 
									THEN 'UN210'
								WHEN D.OriginalSourceGroupID IN ('0007695202','0008843200') AND D.ProductID = 'UL' 
									THEN 'UN310'
								WHEN D.OriginalSourceGroupID IN ('0007695202','0008843200') AND D.ProductID = 'WL' 
									THEN 'UN310'
								WHEN D.OriginalSourceGroupID IN ('41407') AND D.ProductID = 'ACC' 
									THEN 'UN100'
								WHEN D.OriginalSourceGroupID IN ('41407') AND D.ProductID = 'CRITIL' 
									THEN 'UN200'
								WHEN D.OriginalSourceGroupID IN ('41407') AND D.ProductID = 'UL' 
									THEN 'UN300'
								WHEN D.OriginalSourceGroupID IN ('41407') AND D.ProductID = 'WL' 
									THEN 'UN300'
								END as ProductType
				FROM DataIOCaseCustomizationChange D
				WHERE mapJobID = @intJobID
					AND mapErrorCode IS NULL
					AND PolicyChangeCode IN ('T','D','W')) D
		ON D.TaxPayerID = t.TaxPayerID
		AND D.ProductID = t.ProductID
		and D.ProductType = t.ProductType

UPDATE t
SET NoChange = 1 
FROM #tmpCodeP t
	INNER JOIN (SELECT DISTINCT TaxPayerID, 
							ProductID, 					
							CASE 
								WHEN D.OriginalSourceGroupID IN ('0007695202','0008843200') AND D.ProductID = 'ACC' 
									THEN 'UN110'  
								WHEN D.OriginalSourceGroupID IN ('0007695202','0008843200') AND D.ProductID = 'CRITIL' 
									THEN 'UN210'
								WHEN D.OriginalSourceGroupID IN ('0007695202','0008843200') AND D.ProductID = 'UL' 
									THEN 'UN310'
								WHEN D.OriginalSourceGroupID IN ('0007695202','0008843200') AND D.ProductID = 'WL' 
									THEN 'UN310'
								WHEN D.OriginalSourceGroupID IN ('41407') AND D.ProductID = 'ACC' 
									THEN 'UN100'
								WHEN D.OriginalSourceGroupID IN ('41407') AND D.ProductID = 'CRITIL' 
									THEN 'UN200'
								WHEN D.OriginalSourceGroupID IN ('41407') AND D.ProductID = 'UL' 
									THEN 'UN300'
								WHEN D.OriginalSourceGroupID IN ('41407') AND D.ProductID = 'WL' 
									THEN 'UN300'
								END as ProductType
				FROM DataIOCaseCustomizationChange D
				WHERE mapJobID = @intJobID
					AND mapErrorCode IS NULL
					AND PolicyChangeCode IN ('0')) D
		ON D.TaxPayerID = t.TaxPayerID
		AND D.ProductID = t.ProductID
		and D.ProductType = t.ProductType
		
UPDATE D
SET ChangeCode_SSNProductLevel = CASE 
		WHEN Change = 0 AND [Add] = 0 AND Term = 0 THEN '0'
		WHEN Change = 0 AND [Add] = 1 AND Term = 0 AND NoChange = 0 THEN 'A'
		WHEN Change = 0 AND [Add] = 0 AND Term = 1 AND NoChange = 0 THEN 'D'
		ELSE 'C'
	END
FROM DataIOCaseCustomizationChange D
	INNER JOIN #tmpCodeP t
		ON D.TaxPayerID = t.TaxPayerID
		AND D.ProductID = t.ProductID
		and t.ProductType = CASE 
								WHEN D.OriginalSourceGroupID IN ('0007695202','0008843200') AND D.ProductID = 'ACC' 
									THEN 'UN110'  
								WHEN D.OriginalSourceGroupID IN ('0007695202','0008843200') AND D.ProductID = 'CRITIL' 
									THEN 'UN210'
								WHEN D.OriginalSourceGroupID IN ('0007695202','0008843200') AND D.ProductID = 'UL' 
									THEN 'UN310'
								WHEN D.OriginalSourceGroupID IN ('0007695202','0008843200') AND D.ProductID = 'WL' 
									THEN 'UN310'
								WHEN D.OriginalSourceGroupID IN ('41407') AND D.ProductID = 'ACC' 
									THEN 'UN100'
								WHEN D.OriginalSourceGroupID IN ('41407') AND D.ProductID = 'CRITIL' 
									THEN 'UN200'
								WHEN D.OriginalSourceGroupID IN ('41407') AND D.ProductID = 'UL' 
									THEN 'UN300'
								WHEN D.OriginalSourceGroupID IN ('41407') AND D.ProductID = 'WL' 
									THEN 'UN300'
								END

WHERE D.mapJobID = @intJobID
	AND mapErrorCode IS NULL

DROP TABLE #tmpCodeP

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	
  
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END     

IF (@vcRetainTermPrem IS NULL OR @vcRetainTermPrem = '0')
BEGIN
	/******************************************************************  
	   Conslidate Premium at SSN Level
	*******************************************************************/  
	   
	SET @varLogMsg = 'Conslidate Premium at SSN Level'
	  
	UPDATE D
	SET BillPremiumAmount_SSNLevel = PREM.BillPremiumAmount,
		MonthlyPremiumAmount_SSNLevel = PREM.MonthlyPremiumAmount,
		AnnualPremiumAmount_SSNLevel = PREM.AnnualPremiumAmount,
		PolicyBenefitAmount_SSNLevel = PREM.PolicyBenefitAmount
	FROM DataIOCaseCustomizationChange D
		INNER JOIN 
			(	SELECT TaxPayerID,
					   ISNULL(SUM(Convert(Decimal(12,2), BillPremiumAmount)), 0.00) as BillPremiumAmount,
					   ISNULL(SUM(Convert(Decimal(12,2), MonthlyPremiumAmount)), 0.00) as MonthlyPremiumAmount,
					   ISNULL(SUM(Convert(Decimal(12,2), AnnualPremiumAmount)), 0.00) as AnnualPremiumAmount,
					   ISNULL(SUM(Convert(Decimal(12,2), PolicyBenefitAmount)), 0.00) as PolicyBenefitAmount
				FROM DataIOCaseCustomizationChange DW
				WHERE mapJobID = @intJobID
					AND mapErrorCode IS NULL
					AND PolicyChangeCode NOT IN ('D','W','T')
				GROUP BY TaxPayerID) PREM		
			ON D.TaxPayerID = PREM.TaxPayerID
	WHERE D.mapJobID = @intJobID
		AND D.mapErrorCode IS NULL
	  
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	
	  
	IF @@ERROR != 0     
	 BEGIN    
	  SET @intError = 1    
	  GOTO ERRORHANDLER    
	 END     

	/******************************************************************  
	   Conslidate Premium at SSN-Product Level
	*******************************************************************/  
	   
	SET @varLogMsg = 'Conslidate Premium at SSN-Product Level'
	  
	UPDATE D
	SET BillPremiumAmount_SSNProductLevel = PREM.BillPremiumAmount,
		MonthlyPremiumAmount_SSNProductLevel = PREM.MonthlyPremiumAmount,
		AnnualPremiumAmount_SSNProductLevel = PREM.AnnualPremiumAmount,
		PolicyBenefitAmount_SSNProductLevel = PREM.PolicyBenefitAmount
	FROM DataIOCaseCustomizationChange D
		INNER JOIN 
			(	SELECT TaxPayerID,
					   ProductID,
					   ISNULL(SUM(Convert(Decimal(12,2), BillPremiumAmount)), 0.00) as BillPremiumAmount,
					   ISNULL(SUM(Convert(Decimal(12,2), MonthlyPremiumAmount)), 0.00) as MonthlyPremiumAmount,
					   ISNULL(SUM(Convert(Decimal(12,2), AnnualPremiumAmount)), 0.00) as AnnualPremiumAmount,
					   ISNULL(SUM(Convert(Decimal(12,2), PolicyBenefitAmount)), 0.00) as PolicyBenefitAmount
				FROM DataIOCaseCustomizationChange DW
				WHERE mapJobID = @intJobID
					AND mapErrorCode IS NULL
					AND PolicyChangeCode NOT IN ('D','W','T')
				GROUP BY TaxPayerID, ProductID) PREM		
			ON D.TaxPayerID = PREM.TaxPayerID
			AND D.ProductID = PREM.ProductID
	WHERE D.mapJobID = @intJobID
		AND D.mapErrorCode IS NULL
	  
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	
	  
	IF @@ERROR != 0     
	 BEGIN    
	  SET @intError = 1    
	  GOTO ERRORHANDLER    
	 END      

	/******************************************************************  
	   Update Premium For Terms
	*******************************************************************/  
	   
	SET @varLogMsg = 'Update Premium For Terms'
	  
	UPDATE D
	SET BillPremiumAmount_SSNProductLevel = 0.00,
		MonthlyPremiumAmount_SSNProductLevel = 0.00,
		AnnualPremiumAmount_SSNProductLevel = 0.00
	FROM DataIOCaseCustomizationChange D
	WHERE mapJobID = @intJobID
		AND mapErrorCode IS NULL
		AND ChangeCode_SSNProductLevel = 'D'

	UPDATE D
	SET BillPremiumAmount_SSNLevel = 0.00,
		MonthlyPremiumAmount_SSNLevel = 0.00,
		AnnualPremiumAmount_SSNLevel = 0.00
	FROM DataIOCaseCustomizationChange D
	WHERE mapJobID = @intJobID
		AND mapErrorCode IS NULL
		AND ChangeCode_SSNLevel = 'D'	
	  
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	
	  
	IF @@ERROR != 0     
	 BEGIN    
	  SET @intError = 1    
	  GOTO ERRORHANDLER    
	 END      
 END
 ELSE
 BEGIN
	/******************************************************************  
	   Conslidate Premium at SSN Level (include Term Prem)
	*******************************************************************/  
	   
	SET @varLogMsg = 'Conslidate Premium at SSN Level (include Term Prem)'
	  
	UPDATE D
	SET BillPremiumAmount_SSNLevel = PREM.BillPremiumAmount,
		MonthlyPremiumAmount_SSNLevel = PREM.MonthlyPremiumAmount,
		AnnualPremiumAmount_SSNLevel = PREM.AnnualPremiumAmount,
		PolicyBenefitAmount_SSNLevel = PREM.PolicyBenefitAmount
	FROM DataIOCaseCustomizationChange D
		INNER JOIN 
			(	SELECT TaxPayerID,
					   ISNULL(SUM(Convert(Decimal(12,2), BillPremiumAmount)), 0.00) as BillPremiumAmount,
					   ISNULL(SUM(Convert(Decimal(12,2), MonthlyPremiumAmount)), 0.00) as MonthlyPremiumAmount,
					   ISNULL(SUM(Convert(Decimal(12,2), AnnualPremiumAmount)), 0.00) as AnnualPremiumAmount,
					   ISNULL(SUM(Convert(Decimal(12,2), PolicyBenefitAmount)), 0.00) as PolicyBenefitAmount
				FROM DataIOCaseCustomizationChange DW
				WHERE mapJobID = @intJobID
					AND mapErrorCode IS NULL
				GROUP BY TaxPayerID) PREM		
			ON D.TaxPayerID = PREM.TaxPayerID
	WHERE D.mapJobID = @intJobID
		AND D.mapErrorCode IS NULL
	  
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	
	  
	IF @@ERROR != 0     
	 BEGIN    
	  SET @intError = 1    
	  GOTO ERRORHANDLER    
	 END     

	/******************************************************************  
	   Conslidate Premium at SSN-Product Level (include Term Prem)
	*******************************************************************/  
	   
	SET @varLogMsg = 'Conslidate Premium at SSN-Product Level (include Term Prem)'
	  
	UPDATE D
	SET BillPremiumAmount_SSNProductLevel = PREM.BillPremiumAmount,
		MonthlyPremiumAmount_SSNProductLevel = PREM.MonthlyPremiumAmount,
		AnnualPremiumAmount_SSNProductLevel = PREM.AnnualPremiumAmount,
		PolicyBenefitAmount_SSNProductLevel = PREM.PolicyBenefitAmount
	FROM DataIOCaseCustomizationChange D
		INNER JOIN 
			(	SELECT TaxPayerID,
					   ProductID,
					   ISNULL(SUM(Convert(Decimal(12,2), BillPremiumAmount)), 0.00) as BillPremiumAmount,
					   ISNULL(SUM(Convert(Decimal(12,2), MonthlyPremiumAmount)), 0.00) as MonthlyPremiumAmount,
					   ISNULL(SUM(Convert(Decimal(12,2), AnnualPremiumAmount)), 0.00) as AnnualPremiumAmount,
					   ISNULL(SUM(Convert(Decimal(12,2), PolicyBenefitAmount)), 0.00) as PolicyBenefitAmount
				FROM DataIOCaseCustomizationChange DW
				WHERE mapJobID = @intJobID
					AND mapErrorCode IS NULL
				GROUP BY TaxPayerID, ProductID) PREM		
			ON D.TaxPayerID = PREM.TaxPayerID
			AND D.ProductID = PREM.ProductID
	WHERE D.mapJobID = @intJobID
		AND D.mapErrorCode IS NULL
	  
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	
	  
	IF @@ERROR != 0     
	 BEGIN    
	  SET @intError = 1    
	  GOTO ERRORHANDLER    
	 END      
 END

/******************************************************************  
   Map GroupIdentifier and DivisionSectionNumber at SSN Level   
*******************************************************************/  
   
SET @varLogMsg = 'Map GroupIdentifier and DivisionSectionNumber at SSN Level'

UPDATE D
SET GroupIdentifier_SSNLevel = GroupIdentifier,
	DivisionSectionNumber_SSNLevel = DivisionSectionNumber
FROM DataIOCaseCustomizationChange D
	INNER JOIN (SELECT	TaxPayerID, 						
						CASE 
							WHEN AssigningSourceSystemCode = 'CLONE' THEN MAX(SourceDivisionID) 
							ELSE MAX(SourceGroupID) 
						END as GroupIdentifier,
						CASE 
							WHEN AssigningSourceSystemCode = 'CLONE' THEN MAX(BillDivisionSectionCode) 
							ELSE MAX(SourceDivisionID) 
						END as DivisionSectionNumber,
						R
				FROM
					(SELECT TaxPayerID, AssigningSourceSystemCode, SourceDivisionID, SourceGroupID, BillDivisionSectionCode,
						RANK() OVER (PARTITION BY	TaxPayerID 
									 ORDER BY CASE	WHEN AssigningSourceSystemCode = 'CLONE' THEN 0 
													WHEN AssigningSourceSystemCode = 'LF70' THEN 1
													WHEN AssigningSourceSystemCode = 'CIA' THEN 2 ELSE 1 END) as R
					FROM DataIOCaseCustomizationChange
					WHERE mapJobID = @intJobID
						AND mapErrorCode IS NULL) M
				GROUP BY TaxPayerID, AssigningSourceSystemCode, R
				) T
		ON D.TaxPayerID = T.TaxPayerID	
WHERE D.mapJobID = @intJobID
	AND T.R = 1

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END 
 
/******************************************************************  
   Map GroupIdentifier and DivisionSectionNumber at SSNProduct Level   
*******************************************************************/  
   
SET @varLogMsg = 'Map GroupIdentifier and DivisionSectionNumber at SSNProduct Level'	

UPDATE D
SET GroupIdentifier_SSNProductLevel = GroupIdentifier,
	DivisionSectionNumber_SSNProductLevel = DivisionSectionNumber
FROM DataIOCaseCustomizationChange D
	INNER JOIN (SELECT	TaxPayerID, 
						ProductID, 
						CASE 
							WHEN AssigningSourceSystemCode = 'CLONE' THEN MAX(SourceDivisionID) 
							ELSE MAX(SourceGroupID) 
						END as GroupIdentifier,
						CASE 
							WHEN AssigningSourceSystemCode = 'CLONE' THEN MAX(BillDivisionSectionCode) 
							ELSE MAX(SourceDivisionID) 
						END as DivisionSectionNumber,
						R
				FROM
					(SELECT TaxPayerID, ProductID, AssigningSourceSystemCode, SourceDivisionID, SourceGroupID, BillDivisionSectionCode,
						RANK() OVER (PARTITION BY	TaxPayerID, 
													ProductID 
									 ORDER BY CASE	WHEN AssigningSourceSystemCode = 'CLONE' THEN 0 
													WHEN AssigningSourceSystemCode = 'LF70' THEN 1
													WHEN AssigningSourceSystemCode = 'CIA' THEN 2 ELSE 1 END) as R
					FROM DataIOCaseCustomizationChange
					WHERE mapJobID = @intJobID
						AND mapErrorCode IS NULL) M
				GROUP BY TaxPayerID, ProductID, AssigningSourceSystemCode, R
				) T
		ON D.TaxPayerID = T.TaxPayerID
		AND D.ProductID = T.ProductID	
WHERE D.mapJobID = @intJobID
	AND T.R = 1

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END  
 
/******************************************************************  
   Mark Records to Exclude for Full or Change File
   
   For full files, we exclude terms.  For change files, we exclude
   records that have not changed.
*******************************************************************/  
   
SET @varLogMsg = 'Mark Records to Exclude for Full or Change File'

SET @vcIncludeTerms = ISNULL(@vcIncludeTerms, '0')

IF (@varChangesOnly = '0')
BEGIN
	IF (@varGrouping = 'Policy' OR @varGrouping IS NULL)
	BEGIN
		UPDATE D
		SET mapErrorCode = 98
		FROM DataIOCaseCustomizationChange D
		WHERE D.mapJobID = @intJobID
			AND D.mapErrorCode IS NULL
			AND D.ChangeCode_PolicyLevel = 'D'
			AND @vcIncludeTerms = '0'
	END
	ELSE IF (@varGrouping = 'SSN')
	BEGIN
		UPDATE D
		SET mapErrorCode = 98
		FROM DataIOCaseCustomizationChange D
		WHERE D.mapJobID = @intJobID
			AND D.mapErrorCode IS NULL
			AND D.ChangeCode_SSNLevel = 'D'
			AND @vcIncludeTerms = '0'
	END
	ELSE IF (@varGrouping = 'SSNProduct')
	BEGIN
		UPDATE D
		SET mapErrorCode = 98
		FROM DataIOCaseCustomizationChange D
		WHERE D.mapJobID = @intJobID
			AND D.mapErrorCode IS NULL
			AND D.ChangeCode_SSNProductLevel = 'D'
			AND @vcIncludeTerms = '0'
	END
	ELSE
	BEGIN
		SET	@varMessage = @varSPName + ' :: ' + 'VBGrouping Registry Key has an invalid value. Valid values are SSN, SSNProduct, or Policy. A NULL value defaults to Policy.'
		RAISERROR(@varMessage, 16, 1)
	END		
END
IF (@varChangesOnly = '1')
BEGIN
	IF (@varGrouping = 'Policy' OR @varGrouping IS NULL)
	BEGIN
		UPDATE D
		SET mapErrorCode = 98
		FROM DataIOCaseCustomizationChange D
		WHERE D.mapJobID = @intJobID
			AND D.mapErrorCode IS NULL
			AND D.ChangeCode_PolicyLevel = '0'
	END
	ELSE IF (@varGrouping = 'SSN')
	BEGIN
		UPDATE D
		SET mapErrorCode = 98
		FROM DataIOCaseCustomizationChange D
		WHERE D.mapJobID = @intJobID
			AND D.mapErrorCode IS NULL
			AND D.ChangeCode_SSNLevel = '0'
	END
	ELSE IF (@varGrouping = 'SSNProduct')
	BEGIN
		UPDATE D
		SET mapErrorCode = 98
		FROM DataIOCaseCustomizationChange D
		WHERE D.mapJobID = @intJobID
			AND D.mapErrorCode IS NULL
			AND D.ChangeCode_SSNProductLevel = '0'
	END
	ELSE
	BEGIN
		SET	@varMessage = @varSPName + ' :: ' + 'VBGrouping Registry Key has an invalid value. Valid values are SSN, SSNProduct, or Policy. A NULL value defaults to Policy.'
		RAISERROR(@varMessage, 16, 1)
	END		
END

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	
  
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

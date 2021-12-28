CREATE PROCEDURE [stage].[sp_auto_Create_bSwift_V01]
(
	@intClientID int,	
	@intNewbSwiftClientID int,
	@varNewClientName varchar(50),
	@varSafeClientName varchar(50),
	@varFileNamePrefix varchar(255),
	@varFileName varchar(255),
	@varFileNameSuffix varchar(255),
	@varFileNameFormat varchar(10),
	@xmlGroups xml,
	@xmlEBCNs xml,
	@xmlProducts xml,
	@bitBreakOutLife bit,
	@bitFilterEBCNs bit,
	@bitUseBSwiftEEID bit,	
	@intNewJobID int = NULL output
)

AS

/*************************************************************************
Purpose :	Creates a bSwift V01 interface

Created	:	06/13/2013

History	:	

*************************************************************************/
DECLARE	@varMessage	varchar(255)
DECLARE	@varSPName	varchar(50)

DECLARE @intTemplateJobID int = 2875
DECLARE @intTemplateEmpID int = 99999

BEGIN TRAN
BEGIN TRY

IF (@intClientID IS NULL)
BEGIN
	IF (@intNewbSwiftClientID IS NULL OR @varNewClientName IS NULL)
		RAISERROR('Not enough information provided - the bSwift ClientID or Client Name was not provided!', 16, 1)
	
	/*********************************************************************
	 Create New Employer
	*********************************************************************/
	EXEC sp_get_New_Employer_For_Business_Area 	 
		 @intBusinessAreaID		= 3
		,@varEmployerName		= @varNewClientName
		,@intSourceExternalID	= @intNewbSwiftClientID
		,@varExcludeEmpList		= '24,68,99999'
		,@intNewEmployerID		= @intClientID output
END

/*************************************************************************
 Copy Template Job
*************************************************************************/
EXEC sp_auto_CopyJob @intTemplateEmpID, @intTemplateJobID, @intClientID, @intNewJobID output

/******************************************************************  
  Clean Up Business Rule Names  
*******************************************************************/  
UPDATE mbr
SET RuleName = REPLACE(RuleName,'COPY OF ','')
FROM mapBusinessRules mbr
WHERE mapJobsID = @intNewJobID
	AND RuleName LIKE 'COPY OF %'

/*************************************************************************
 Update FileCreator
*************************************************************************/
UPDATE mfc
SET  FileNamePrefix = @varFileNamePrefix
	,FileName = @varFileName
	,FileNameSuffix = @varFileNameSuffix
	,FileDirectory = REPLACE(FileDirectory,'Client',@varSafeClientName)
	,DataChangeDate = GETDATE()
	,AuditLogonID = SUSER_SNAME()
FROM mapFileCreator mfc
WHERE mapJobsID = @intNewJobID

/*************************************************************************
 Update mapJobsRegistry StaticFileName (if applicable)
*************************************************************************/
IF (ISNUMERIC(@varFileNameFormat) = 1)
BEGIN
	EXEC sp_update_Job_Registry_Value @intNewJobID, 'StaticFileName', @varFileNameFormat
END

/*************************************************************************
 Update Job Name
*************************************************************************/
UPDATE mapJobs
SET JobName = 'V01 VB Load'
WHERE mapJobsID = @intNewJobID

/*************************************************************************
 Populate mapJobVBGroup
*************************************************************************/
INSERT INTO mapJobVBGroup
(
	 mapJobID
	,GroupID
	,GroupDescription
	,ConversionValue
	,Active
	,DataChangeDate
	,AuditLogonID
)
SELECT
	 @intNewJobID
	,tbl.col.value('@GroupID[1]', 'varchar(10)')
	,tbl.col.value('@GroupName[1]', 'varchar(60)')
	,NULL
	,1
	,GETDATE()
	,SUSER_SNAME()
FROM @xmlGroups.nodes('/rows/row') tbl(col)

/*************************************************************************
 Populate mapJobVBProduct
*************************************************************************/
INSERT INTO mapJobVBProduct
(
	 mapJobID
	,ProductID
	,ProductDescription
	,ConversionValue
	,Active
	,DataChangeDate
	,AuditLogonID
)
SELECT
	 @intNewJobID
	,tbl.col.value('@ProductID[1]', 'varchar(20)')
	,tbl.col.value('@BusinessLineCode[1]', 'varchar(255)')
	,tbl.col.value('@ConversionValue[1]', 'varchar(255)')
	,tbl.col.value('@Active[1]', 'bit')
	,GETDATE()
	,SUSER_SNAME()
FROM @xmlProducts.nodes('/rows/row') tbl(col)

/*************************************************************************
 Update Dynamic Mapping to use bSwift EEID
*************************************************************************/
IF (@bitUseBSwiftEEID = 1)
BEGIN
	INSERT INTO mapDMField
	(
		 mapJobsID
		,mapDMTableID
		,InsertFieldName
		,ColumnOrder
		,mapDMMapTypeID
		,SelectTableName
		,SelectTableAlias
		,SelectFieldName
		,SelectConstant
		,SelectSpecialFieldData
		,DataChangeDate
	)
	SELECT
		 @intNewJobID
		,jt.mapDMTableID
		,f.InsertFieldName
		,f.ColumnOrder
		,f.mapDMMapTypeID
		,'bSwiftEmployeeInfo'
		,'EI'
		,'employeeID'
		,NULL
		,NULL
		,GETDATE()
	FROM mapJobsDMTable jt
		INNER JOIN mapDMField f
			ON jt.mapDMTableID = f.mapDMTableID
	WHERE f.InsertFieldName = 'Field1'
		AND f.mapJobsID = -2
		AND jt.mapJobsID = @intNewJobID
END

/*************************************************************************
 Create Business Rule and Process Order to filter EBCNs
*************************************************************************/
IF (@bitFilterEBCNs = 1)
BEGIN
	DECLARE @varEBCNList varchar(2000)
	
	DECLARE @intBusinessRuleID INT = (SELECT MAX(mapBusinessRulesID) + 1 FROM mapBusinessRules)
	
	DECLARE @varFilterSql varchar(2047) = 
	'DELETE FROM voldmCaseCustomizationChange WHERE mapJobID = @intJobsID AND SourceDivisionID NOT IN (?EBCNs) 
	DELETE FROM voldmPolicyCurrent WHERE mapJobID = @intJobsID AND SourceDivisionID NOT IN (?EBCNs)'
	
	SELECT @varEBCNList = ISNULL(@varEBCNList + ',','') + '''' + tbl.col.value('@Value[1]', 'varchar(255)') + ''''
	FROM @xmlEBCNs.nodes('/rows/row') tbl(col)
	
	SET @varFilterSql = REPLACE(@varFilterSql,'?EBCNs',@varEBCNList)
	
	INSERT INTO mapBusinessRules
	(
		 mapBusinessRulesID
		,mapEmployersID
		,mapJobsID
		,RuleName
		,mapSysProcessTypesID
		,SQLorSP
		,SystemRule
		,Active
	)
	SELECT
		 @intBusinessRuleID
		,mapEmployersID
		,mapJobsID
		,'Filter EBCNs'
		,2
		,@varFilterSql
		,0
		,1
	FROM mapJobs
	WHERE mapJobsID = @intNewJobID
	
	INSERT INTO mapProcessOrder
	(
		 mapEmployersID
		,mapJobsID
		,ProcessOrder
		,mapFunctionsID
		,UsesMapFileLoadLogID
		,TableName
		,TableFieldName
		,Value
		,ProcessDescription
		,ActiveProcess
		,WebActive
		,DataChangeDate
		,AuditLogonID	
	)
	SELECT 
		 mapEmployersID
		,mapJobsID
		,35
		,2
		,0
		,NULL
		,NULL
		,@intBusinessRuleID
		,'Filter EBCNs'
		,1
		,1
		,GETDATE()
		,SUSER_SNAME()
	FROM mapJobs
	WHERE mapJobsID = @intNewJobID
END

/*************************************************************************
 Create Conversions for Life Products if Applicable
*************************************************************************/
IF (@bitBreakOutLife = 1)
BEGIN
	INSERT INTO Conversion
	(
		 MapEmployersID
		,MapJobsID
		,TableName
		,ColumnName
		,MethodType
		,CodeValue
		,DecodeValue
		,AdditionalClause
	)
	SELECT
		 MapEmployersID
		,MapJobsID
		,TableName
		,ColumnName
		,MethodType
		,CodeValue
		,DecodeValue
		,AdditionalClause
	FROM
	(
		SELECT DISTINCT MapEmployersID, MapJobsID, TableName, ColumnName, MethodType
		FROM Conversion
		WHERE MapJobsID = @intNewJobID
	) x

	CROSS JOIN

	(
		SELECT DISTINCT 
			 SourceProductID as CodeValue
			,SourceProductID + PolicyRelationShipCode as DecodeValue
			,'AND PolicyRelationShipCode = ''' + PolicyRelationShipCode + '''' as AdditionalClause
		FROM voldmGroupProducts v
			 , (
				SELECT 'E' as PolicyRelationShipCode UNION
				SELECT 'S' as PolicyRelationShipCode UNION
				SELECT 'C' as PolicyRelationShipCode) p
		WHERE GroupID IN 
			(SELECT DISTINCT tbl.col.value('@GroupID[1]', 'varchar(60)') AS GroupID					
			 FROM @xmlGroups.nodes('/rows/row') tbl(col))
			 AND BusinessLineCode = 'Life'
			 AND SourceProductID NOT IN (SELECT DISTINCT CodeValue FROM Conversion WHERE MapJobsID = @intNewJobID)
	) y
	ORDER BY CodeValue, TableName, DecodeValue
END
ELSE
BEGIN
	DELETE FROM Conversion 
	WHERE mapJobsID = @intNewJobID
END

END TRY
BEGIN CATCH
	--Get the SP Name from the SysObjects Table
	SELECT @varSPName = Name FROM SysObjects WHERE ID = @@PROCID
	
	-- Store the Error Message in the var
	SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)
	
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	IF @@TRANCOUNT > 0
		ROLLBACK TRANSACTION

	RAISERROR(@varMessage, 16, 1)

END CATCH

IF @@TRANCOUNT > 0
	COMMIT TRANSACTION;

GO

EXEC DBA.StageToDBO

GO

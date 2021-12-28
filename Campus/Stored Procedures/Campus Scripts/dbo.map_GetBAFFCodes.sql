if exists (select * from sysobjects where id = object_id(N'[dbo].[map_GetBAFFCodes]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[map_GetBAFFCodes]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO



CREATE procedure dbo.map_GetBAFFCodes
				(
				@intEmployersID int
				)

/*******************************************************************************************
	PURPOSE:	This will return the BAFF Codes for an Employer

	INPUT:		@intmapJobsID		map Job ID
								
	OUTPUT:		Error code

	AUTHORS:	Christopher Richards	
				
********************************************************************************************/

AS

SET NOCOUNT ON

DECLARE @intErr		int
DECLARE	@vcMsg		varchar(255)


/*******************************************************************************
Get the Employer
*******************************************************************************/
SELECT	Name
FROM	Employers
WHERE	EmployersID = @intEmployersID


/*******************************************************************************
Get the Locations
*******************************************************************************/
SELECT	EL.EmployerKey as BAFFEmployersLocationCode,
		EL.Name
FROM	EmployersLocation EL
WHERE	EL.EmployersID = @intEmployersID
AND		EL.LocationFlag = 0
ORDER 	BY 
		EL.EmployerKey
		
		
/*******************************************************************************
Get the Product BAFF codes
*******************************************************************************/
SELECT	P.EmployerKey as BAFFProductCode,
		P.ProductName
FROM	Products P
WHERE	P.EmployersID = @intEmployersID
ORDER	BY
		CAST(P.EmployerKey as int)


/*******************************************************************************
Get the Option BAFF codes
*******************************************************************************/
SELECT	P.EmployerKey as BAFFProductCode,
		P.ProductName,
		O.EmployerKey	as BAFFOptionCode,
		O.OptionName,
		OCL.eeCoverageLevelsID as BAFFCoverageLevelCode,
		OCL.CoverageName
FROM	Products P
		INNER JOIN Options O ON P.ProductsID = O.ProductsID
							AND	P.EmployersID = O.EmployersID
		LEFT JOIN OptionsCoverageLevels OCL ON O.OptionsID = OCL.OptionsID
							AND	O.EmployersID = OCL.EmployersID
WHERE	O.EmployersID = @intEmployersID
AND		P.EmployersID = @intEmployersID
ORDER	BY
		CAST(P.EmployerKey as int),
		CAST(O.EmployerKey as int),
		OCL.eeCoverageLevelsID
		


/*******************************************************************************
Get the Class BAFF codes
*******************************************************************************/
SELECT	EmployerKey as BAFFClassCode,
		ClassName
FROM	Classes
WHERE	EmployersID = @intEmployersID
ORDER	BY
		CAST(EmployerKey as int)
	

/*******************************************************************************
Get the PayCycle BAFF codes
*******************************************************************************/
SELECT	EmployerKey as BAFFPayCycleCode,
		PayCycleName
FROM	PayCycle
WHERE	EmployersID = @intEmployersID
ORDER	BY
		CAST(EmployerKey as int)
		

/*******************************************************************************
Get the Org Field Labels
*******************************************************************************/
SELECT	OrgField1Label,
		OrgField2Label,
		OrgField3Label,
		OrgField4Label,
		OrgField5Label,
		OrgField6Label,
		OrgField7Label,
		OrgField8Label,
		OrgField9Label
FROM	EmployerOrgLabel
WHERE	EmployersID = @intEmployersID

		
/*******************************************************************************
Get the Org Field Values BAFF Codes
*******************************************************************************/
CREATE TABLE #tmpOrgFields
		(
		OrgField		int,
		OrgFieldLabel	varchar(255)
		)
		

INSERT INTO #tmpOrgFields (OrgField, OrgFieldLabel) SELECT 1, OrgField1Label FROM EmployerOrgLabel WHERE EmployersID = @intEmployersID
INSERT INTO #tmpOrgFields (OrgField, OrgFieldLabel) SELECT 2, OrgField2Label FROM EmployerOrgLabel WHERE EmployersID = @intEmployersID
INSERT INTO #tmpOrgFields (OrgField, OrgFieldLabel) SELECT 3, OrgField3Label FROM EmployerOrgLabel WHERE EmployersID = @intEmployersID
INSERT INTO #tmpOrgFields (OrgField, OrgFieldLabel) SELECT 4, OrgField4Label FROM EmployerOrgLabel WHERE EmployersID = @intEmployersID
INSERT INTO #tmpOrgFields (OrgField, OrgFieldLabel) SELECT 5, OrgField5Label FROM EmployerOrgLabel WHERE EmployersID = @intEmployersID
INSERT INTO #tmpOrgFields (OrgField, OrgFieldLabel) SELECT 6, OrgField6Label FROM EmployerOrgLabel WHERE EmployersID = @intEmployersID
INSERT INTO #tmpOrgFields (OrgField, OrgFieldLabel) SELECT 7, OrgField7Label FROM EmployerOrgLabel WHERE EmployersID = @intEmployersID
INSERT INTO #tmpOrgFields (OrgField, OrgFieldLabel) SELECT 8, OrgField8Label FROM EmployerOrgLabel WHERE EmployersID = @intEmployersID
INSERT INTO #tmpOrgFields (OrgField, OrgFieldLabel) SELECT 9, OrgField9Label FROM EmployerOrgLabel WHERE EmployersID = @intEmployersID

SELECT	T.OrgField as OrgFieldNumber,
		T.OrgFieldLabel,
		O.OrgFieldValue,
		O.EmployerKey as BAFFOrgFieldCode
FROM	#tmpOrgFields T
		INNER JOIN OrgFieldsValues O ON T.OrgFieldLabel = O.OrgFieldLabel
WHERE	O.EmployersID = @intEmployersID
ORDER 	BY
		T.OrgField,
		O.EmployerKey

DROP TABLE #tmpOrgFields




SET @intErr = @@Error

IF @intErr != 0
	BEGIN
		GOTO ERROR_HANDLER
	END



RETURN @intErr

ERROR_HANDLER:
	BEGIN
		SET @vcMsg = 'Error In the SP$'

		RAISERROR(@vcMsg, 16, 1)

		RETURN @intErr
	END


GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


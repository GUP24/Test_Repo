if exists (select * from sysobjects where id = object_id(N'[dbo].[map_GetBAFFCodesOrgFieldsValuesForEmployer]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[map_GetBAFFCodesOrgFieldsValuesForEmployer]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO



CREATE procedure dbo.map_GetBAFFCodesOrgFieldsValuesForEmployer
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

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)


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
		O.*
FROM	#tmpOrgFields T
		INNER JOIN OrgFieldsValues O ON T.OrgFieldLabel = O.OrgFieldLabel
WHERE	O.EmployersID = @intEmployersID
ORDER 	BY
		T.OrgField,
		O.EmployerKey

DROP TABLE #tmpOrgFields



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
			WHEN 1 THEN 'General Error'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


GO
GRANT EXECUTE ON [dbo].[map_GetBAFFCodesOrgFieldsValuesForEmployer] TO eeMapper
GO




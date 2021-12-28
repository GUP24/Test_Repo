
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[Stp_GetList]') 
			AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[Stp_GetList]
GO

SET QUOTED_IDENTIFIER  OFF  SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE [dbo].[Stp_GetList]
(
	@EmployersID 	INT, 
	@TableName 	VARCHAR(100), 
	@IDProperty 	VARCHAR(100),
	@AdminID 	INT
)
/******************************************************************************************
PROCEDURE NAME:	Stp_GetList
AUTHOR:		
DATE CREATED:	
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
06/06/2002	Subhash		Procedure Encrypted
06/28/2002	smannam		Removed Temp table
07/07/2002	Subhash		New condition added for new table 'eeDynamicTableListValue'
09/13/2002	Subhash		Added NextYearPayCycle Condition for nextyear salaries
02/07/2003	Subhash		New Table PersonAdditionalInfo data is queried for EthnicCode,CitizenshipStatus,HealthRelatedCode
10/12/2006	Subhash		EmployerLocation values are returned for EE
********************************************************************************************/

AS

SET NOCOUNT ON

IF @TableName = 'PayCycle'
BEGIN
	SELECT DISTINCT PayCycleID CaptionID, rtrim(ltrim(PayCycleName + ' - ' + cast(NbOfPayChecks as varchar(100)))) CaptionValue FROM Paycycle WHERE employersid = @employersid Order by PayCycleID
END
Else IF @TableName = 'NextYearPayCycle'
BEGIN
	SELECT DISTINCT PayCycleID CaptionID, rtrim(ltrim(PayCycleName + ' - ' + cast(NbOfPayChecks as varchar(100)))) CaptionValue FROM NextYearPaycycle WHERE employersid = @employersid Order by PayCycleID
END
ELSE IF @TableName = 'eeSalutation'
BEGIN
	SELECT DISTINCT eeSalutationID CaptionID, Description CaptionValue FROM eeSalutation Order by Description
END
ELSE IF @TableName = 'eeMaritalStatus'
BEGIN
	SELECT DISTINCT eeMaritalStatusID CaptionID, MaritalStatusName CaptionValue FROM eeMaritalStatus  Order by MaritalStatusName
END
ELSE IF @TableName = 'OrgFieldsValues'
BEGIN
	IF LTRIM(SUBSTRING(@IDProperty, 9, 1)) = '1'
	BEGIN
		SELECT DISTINCT OrgFieldID CaptionID, OrgFieldValue CaptionValue 
		FROM OrgFieldsValues, EmployerOrgLabel 
		WHERE RTRIM(LTRIM(EmployerOrgLabel.OrgField1label)) = RTRIM(LTRIM(OrgFieldsValues.OrgFieldLabel)) 
		AND OrgFieldsValues.employersid= EmployerOrgLabel.employersid
		AND OrgFieldsValues.employersid = @EmployersID 
		Order by OrgFieldValue
	END
	ELSE IF LTRIM(SUBSTRING(@IDProperty, 9, 1)) = '2'
	BEGIN
		SELECT DISTINCT OrgFieldID CaptionID, OrgFieldValue CaptionValue 
		FROM OrgFieldsValues, EmployerOrgLabel 
		WHERE RTRIM(LTRIM(EmployerOrgLabel.OrgField2label)) = RTRIM(LTRIM(OrgFieldsValues.OrgFieldLabel)) 
		AND OrgFieldsValues.employersid= EmployerOrgLabel.employersid
		AND OrgFieldsValues.employersid = @EmployersID 
		Order by OrgFieldValue
	END
	ELSE IF LTRIM(SUBSTRING(@IDProperty, 9, 1)) = '3'
	BEGIN
		SELECT DISTINCT OrgFieldID CaptionID, OrgFieldValue CaptionValue 
		FROM OrgFieldsValues, EmployerOrgLabel 
		WHERE RTRIM(LTRIM(EmployerOrgLabel.OrgField3label)) = RTRIM(LTRIM(OrgFieldsValues.OrgFieldLabel)) 
		AND OrgFieldsValues.employersid= EmployerOrgLabel.employersid
		AND OrgFieldsValues.employersid = @EmployersID 
		Order by OrgFieldValue
	END
	ELSE IF LTRIM(SUBSTRING(@IDProperty, 9, 1)) = '4'
	BEGIN
		SELECT DISTINCT OrgFieldID CaptionID, OrgFieldValue CaptionValue 
		FROM OrgFieldsValues, EmployerOrgLabel 
		WHERE RTRIM(LTRIM(EmployerOrgLabel.OrgField4label)) = RTRIM(LTRIM(OrgFieldsValues.OrgFieldLabel)) 
		AND OrgFieldsValues.employersid= EmployerOrgLabel.employersid 
		AND OrgFieldsValues.employersid = @EmployersID 
		Order by OrgFieldValue
	END
	ELSE IF LTRIM(SUBSTRING(@IDProperty, 9, 1)) = '5'
	BEGIN
		SELECT DISTINCT OrgFieldID CaptionID, OrgFieldValue CaptionValue 
		FROM OrgFieldsValues, EmployerOrgLabel 
		WHERE RTRIM(LTRIM(EmployerOrgLabel.OrgField5label)) = RTRIM(LTRIM(OrgFieldsValues.OrgFieldLabel)) 
		AND OrgFieldsValues.employersid= EmployerOrgLabel.employersid  
		AND OrgFieldsValues.employersid = @EmployersID 
		Order by OrgFieldValue
	END
	ELSE IF LTRIM(SUBSTRING(@IDProperty, 9, 1)) = '6'
	BEGIN
		SELECT DISTINCT OrgFieldID CaptionID, OrgFieldValue CaptionValue 
		FROM OrgFieldsValues, EmployerOrgLabel 
		WHERE RTRIM(LTRIM(EmployerOrgLabel.OrgField6label)) = RTRIM(LTRIM(OrgFieldsValues.OrgFieldLabel)) 
		AND OrgFieldsValues.employersid= EmployerOrgLabel.employersid
		AND OrgFieldsValues.employersid = @EmployersID 
		Order by OrgFieldValue
	END
	ELSE IF LTRIM(SUBSTRING(@IDProperty, 9, 1)) = '7'
	BEGIN
		SELECT DISTINCT OrgFieldID CaptionID, OrgFieldValue CaptionValue 
		FROM OrgFieldsValues, EmployerOrgLabel 
		WHERE RTRIM(LTRIM(EmployerOrgLabel.OrgField7label)) = RTRIM(LTRIM(OrgFieldsValues.OrgFieldLabel)) 
		AND OrgFieldsValues.employersid= EmployerOrgLabel.employersid 
		AND OrgFieldsValues.employersid = @EmployersID 
		Order by OrgFieldValue
	END
	ELSE IF LTRIM(SUBSTRING(@IDProperty, 9, 1)) = '8'
	BEGIN
		SELECT DISTINCT OrgFieldID CaptionID, OrgFieldValue CaptionValue 
		FROM OrgFieldsValues, EmployerOrgLabel 
		WHERE RTRIM(LTRIM(EmployerOrgLabel.OrgField8label)) = RTRIM(LTRIM(OrgFieldsValues.OrgFieldLabel)) 
		AND OrgFieldsValues.employersid= EmployerOrgLabel.employersid
		AND OrgFieldsValues.employersid = @EmployersID 
		Order by OrgFieldValue
	END
	ELSE IF LTRIM(SUBSTRING(@IDProperty, 9, 1)) = '9'
	BEGIN
		SELECT DISTINCT OrgFieldID CaptionID, OrgFieldValue CaptionValue 
		FROM OrgFieldsValues, EmployerOrgLabel 
		WHERE RTRIM(LTRIM(EmployerOrgLabel.OrgField9label)) = RTRIM(LTRIM(OrgFieldsValues.OrgFieldLabel)) 
		AND OrgFieldsValues.employersid= EmployerOrgLabel.employersid
		AND OrgFieldsValues.employersid = @EmployersID 
		Order by OrgFieldValue
	END
END
ELSE IF @TableName = 'eePersonStatus'
BEGIN
	SELECT DISTINCT eePersonStatusID CaptionID, PersonStatusName CaptionValue FROM EmployerPersonStatus WHERE EmployersID = @EmployersID 
	order by PersonStatusName
END
ELSE IF @TableName = 'eeGender'
BEGIN
	SELECT DISTINCT eeGenderID CaptionID, GenderName CaptionValue FROM eeGender Order by GenderName
END
ELSE IF @TableName = 'EmployersLocation'
BEGIN
	SELECT Distinct dbo.EmployersLocation.EmployersLocationID CaptionID, dbo.EmployersLocation.Name CaptionValue 
	FROM dbo.EmpLocationAdmin 
	INNER JOIN dbo.EmployersLocation ON dbo.EmpLocationAdmin.EmployersLocationID = dbo.EmployersLocation.EmployersLocationID AND 
	    	dbo.EmpLocationAdmin.EmployersID = dbo.EmployersLocation.EmployersID 
	WHERE  dbo.EmpLocationAdmin.AdministrationID = CASE When @AdminID > 0 Then @AdminID ELSE dbo.EmpLocationAdmin.AdministrationID END
		AND dbo.EmpLocationAdmin.EmployersID = @employersid
	Order by CaptionValue
END
ELSE IF @TableName = 'eeStates'
BEGIN
	SELECT DISTINCT State CaptionID, State CaptionValue FROM eeStates  Order by State
END
ELSE IF @TableName = 'Classes'
BEGIN
	SELECT DISTINCT eeClassID CaptionID, ClassName CaptionValue FROM Classes WHERE employersid = @employersid  Order by ClassName
END
ELSE IF @TableName = 'eeListValue'
BEGIN
	SELECT DISTINCT eeListValueID CaptionID, ParameterValue CaptionValue FROM eeListValue WHERE eeParametersID = 0  Order by ParameterValue
END
ELSE IF @TableName = 'eeDynamicTableListValue'
BEGIN
	if @IDProperty = 'OIInsuranceType'
		SELECT DISTINCT ListID CaptionID, ListValue CaptionValue FROM eeDynamicTableListValue WHERE eeDynamicColumnsID = 112 Order by ListValue
	else if @IDProperty = 'ResponsiblePayerSequence'
		SELECT DISTINCT ListID CaptionID, ListValue CaptionValue FROM eeDynamicTableListValue WHERE eeDynamicColumnsID = 120 Order by ListValue 
	else if @IDProperty = 'EthnicCode'
		SELECT DISTINCT ListID CaptionID, ListValue CaptionValue FROM eeDynamicTableListValue WHERE eeDynamicColumnsID = 125 Order by ListValue
	else if @IDProperty = 'CitizenshipStatus'
		SELECT DISTINCT ListID CaptionID, ListValue CaptionValue FROM eeDynamicTableListValue WHERE eeDynamicColumnsID = 126 Order by ListValue
	else if @IDProperty = 'HealthRelatedCode'
		SELECT DISTINCT ListID CaptionID, ListValue CaptionValue FROM eeDynamicTableListValue WHERE eeDynamicColumnsID = 127 Order by ListValue
	
END


GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO



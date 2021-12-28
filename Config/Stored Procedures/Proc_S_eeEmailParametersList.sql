SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_eeEmailParametersList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_eeEmailParametersList]
GO

Create Procedure stp_S_eeEmailParametersList
	@EmailTemplatesID int ,
	@CNFServerInfoID int
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 1/9/2003
	Created By		: Yogesh 
	Description		: This Procedure lists the parameters that are required for the Email

	Modification Date	: 3/3/2003
	Modified By		: yogesh
	Description		: This proceduree has been modified to handle the new Email Configuration data
	model. Added a IsConfigured Flag to the List for indicating whether the particular Parameter
	is configured for the Email
**/

/** Test Variable Definition
Declare @eeEmailTemplatesID int
Declare @CNFServerInfoID int

Set @eeEmailTemplatesID = 1
Set @CNFServerInfoID = 1
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1000)

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	/** 3/3/2003 START **/
	Set @cmd =  ' Select Distinct eetp.eeEmailParametersID,eeep.ParamName,eeep.ParamVariableName,
	Case (Select count(*) from '+ltrim(@CampDBName)+'.dbo.EmailTemplateParameters Where EmailTemplateID  = '+ltrim(@EmailTemplatesID)+'
	and eeEmailParametersID = eetp.eeEmailParametersID) When 1 Then 1 Else 0 End as IsConfigured
	from '+ltrim(@CampDBName)+'.dbo.EmailTemplates eet INNER JOIN '+ltrim(@CampDBName)+'.dbo.eeEmailTemplateParameters eetp
	ON eet.eeEmailTypesID = eetp.eeEmailTypeID INNER JOIN '+ltrim(@CampDBName)+'.dbo.eeEmailParameters eeep
	ON eetp.eeEmailParametersID = eeep.eeEmailParametersID Where eet.EmailTemplateID = '+ltrim(@EmailTemplatesID)+' 
	Order By eetp.eeEmailParametersID '
	/** 3/3/2003 END **/
	Exec (@cmd)

END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_S_eeEmailParametersList to configuser
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_M_EmailParameters]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_M_EmailParameters]
GO

Create Procedure stp_M_EmailParameters
	@EmailTemplateID int,
	@eeEmailParametersID int,
	@IsConfigured tinyint,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@ReturnCode int Output
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/3/2003
	Created By		: yogesh
	Description		: This procedure modifies the Parameters of a specific email.

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1000)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @ParamCount int

BEGIN
	
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	Set @cmd1 = N''+' Select @ParamCount  = count(*) from '+ltrim(@CampDBName)+'.dbo.EmailTemplateParameters Where
	 EmailTemplateID = '+ltrim(@EmailTemplateID)+' and eeEmailParametersID = '+ltrim(@eeEmailParametersID)
	Set @paramdef = N' @ParamCount int Output '
	Exec sp_executesql @cmd1,@paramdef,@ParamCount Output
	
	If @IsConfigured = 2
		BEGIN
			If @ParamCount > 0
				BEGIN
					Set @ReturnCode = 2
					GOTO ReturnResult
				END
				
			Set @cmd = ' Insert into  '+ltrim(@CampDBName)+'.dbo.EmailTemplateParameters (EmailTemplateID,eeEmailParametersID,
			AuditLogonID) Values ('+ltrim(@EmailTemplateID)+','+ltrim(@eeEmailParametersID)+','+ltrim(@AuditLogonID)+')'

			Exec (@cmd)

			If @@Error != 0
				BEGIN
					Set @ReturnCode = 1
					GOTO ReturnResult
				END

			Set @ReturnCode = 0
		END
	Else If @IsConfigured = 4
		BEGIN
			If @ParamCount = 0
				BEGIN
					Set @ReturnCode = 2
					GOTO ReturnResult
				END

			Set @cmd = ' Delete from '+ltrim(@CampDBName)+'.dbo.EmailTemplateParameters Where EmailTemplateID = '+ltrim(@EmailTemplateID)+' and
			eeEmailParametersID = '+ltrim(@eeEmailParametersID)

			Exec (@cmd)

			If @@Error != 0
				BEGIN
					Set @ReturnCode = 1
					GOTO ReturnResult
				END

			Set @ReturnCode = 0
		END
	Else
		BEGIN
			Set @ReturnCode = 2
			GOTO ReturnResult
		END
		
ReturnResult:
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_M_EmailParameters to configuser
GO

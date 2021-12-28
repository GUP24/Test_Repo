SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_M_ClassesOptions    Script Date: 6/5/2002 2:49:21 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_M_ClassesOptions]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_M_ClassesOptions]
GO
/****** Object:  Stored Procedure dbo.stp_M_ClassesOptions    Script Date: 05/01/2002 3:10:10 PM ******/
Create Procedure stp_M_ClassesOptions
	@eeClassID int,
	@EmployersID int,
	@ProductsID int,
	@OptionsID int,
	@EmployerKey varchar(30) = Null,	
	@IsSelected tinyint = 0,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@NYFlag tinyint  = 0,	
	@ReturnCode int Output
WITH ENCRYPTION	
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		:4/1/2002
	Created By			: Yogesh P
	Description			: This Procedure modifies data in the ClassesOptions table

	Modification Date	:
	Modified By			:
	Description			:
**/
/** No Change for Ver 4.5**/
/** Test Variable Definition

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)

Declare @CYClassesOptionsCount int
Declare @NYClassesOptionsCount int
Declare @ProcessFlag int


Set @Str1 = 'Null'
Set @ReturnCode = 1
Set @ProcessFlag = 0

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output

	If @CampDBName ! = ""
		BEGIN
			Set @cmd = 'Select @CYClassesOptionsCount = count(*) from '+ltrim(@CampDBName)+'.dbo.ClassesOptions Where
						eeClassID = '+ltrim(@eeClassID)+' and ProductsID ='+ltrim(@ProductsID)+' and OptionsID = '+ltrim(@OptionsID)
			Set @cmd1 = N''+ltrim(@cmd)+''
			Set @paramdef = N' @CYClassesOptionsCount int Output ' 
			Exec sp_executesql @cmd1,@paramdef,@CYClassesOptionsCount Output

			Set @cmd1 = ""
			Set @paramdef = ""
			Set @cmd =""

			Set @cmd = 'Select @NYClassesOptionsCount = count(*) from '+ltrim(@CampDBName)+'.dbo.NextYearClassesOptions Where
						eeClassID = '+ltrim(@eeClassID)+' and ProductsID ='+ltrim(@ProductsID)+' and OptionsID = '+ltrim(@OptionsID)
			Set @cmd1 = N''+ltrim(@cmd)+''
			Set @paramdef = N' @NYClassesOptionsCount int Output ' 
			Exec sp_executesql @cmd1,@paramdef,@NYClassesOptionsCount Output

			Set @cmd1 = ""
			Set @paramdef = ""
			Set @cmd =""

			If @NYFlag = 0
				BEGIN
					If @CYClassesOptionsCount = 0
						Exec stp_I_ClassesOptions @eeClassID,@EmployersID,@ProductsID,@OptionsID,
									@EmployerKey,@AuditLogonID,@CNFServerInfoID,@NYFlag,@ReturnCode Output
					Else
						Exec stp_U_ClassesOptions @eeClassID,@EmployersID,@ProductsID,@OptionsID,
									@EmployerKey,@AuditLogonID,@CNFServerInfoID,@NYFlag,@ReturnCode Output

				END
			Else If @NYFlag = 1
				BEGIN
					If @NYClassesOptionsCount = 0
						Exec stp_I_ClassesOptions @eeClassID,@EmployersID,@ProductsID,@OptionsID,
									@EmployerKey,@AuditLogonID,@CNFServerInfoID,@NYFlag,@ReturnCode Output

					Else
						Exec stp_U_ClassesOptions @eeClassID,@EmployersID,@ProductsID,@OptionsID,
									@EmployerKey,@AuditLogonID,@CNFServerInfoID,@NYFlag,@ReturnCode Output

				END
			Else If @NYFlag = 2
				BEGIN
					If (@CYClassesOptionsCount  = 0 and @NYClassesOptionsCount = 0)
						Exec stp_I_ClassesOptions @eeClassID,@EmployersID,@ProductsID,@OptionsID,
									@EmployerKey,@AuditLogonID,@CNFServerInfoID,@NYFlag,@ReturnCode Output

					Else
						Exec stp_U_ClassesOptions @eeClassID,@EmployersID,@ProductsID,@OptionsID,
									@EmployerKey,@AuditLogonID,@CNFServerInfoID,@NYFlag,@ReturnCode Output

				END
		END
END	

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_M_ClassesOptions to configuser
GO
 



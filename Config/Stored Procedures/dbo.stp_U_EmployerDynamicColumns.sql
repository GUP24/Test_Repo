SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_U_EmployerDynamicColumns    Script Date: 6/5/2002 2:49:25 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_U_EmployerDynamicColumns]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_U_EmployerDynamicColumns]
GO
/********************************************** NOT IN USE**********************************************/

/****** Object:  Stored Procedure dbo.stp_U_EmployerDynamicColumns    Script Date: 05/01/2002 3:04:34 PM ******/

/**CREATE Procedure stp_U_EmployerDynamicColumns
	@EmployersID int,
	@LabelName varchar(100),
	@LabelValue varchar(50) = Null,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@ReturnCode int Output

as


	*********COMMENT INFORMATION*******
	Creation Date 		: 3/7/2002
	Created By		: Yogesh P
	Description		: This Procedure updates the Employer specific DynamicColumn information

	Modification Date	:
	Modified By		:
	Description		:


 Test Variable Definition 
Declare	@EmployersID int
Declare	@LabelName varchar(100)
Declare	@LabelValue varchar(50)
Declare	@AuditLogonID int
Declare	@ReturnCode int

Set @EmployersID = 63
Set @LabelName = "OrgField1Label"
--Set @LabelValue = "Testing Stored Procedure"
Set @AuditLogonID = 123

End Test Variable Definition 


Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)

Set @Str1 = 'Null'
Set @ReturnCode = 1

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID , @CampDBName output

	If @CampDBName != ""
		BEGIN
		
			Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.Employers
					Set	'+ltrim(@LabelName)+' = '+isnull('"'+ltrim(@LabelValue)+'"',@Str1)+',
						AuditLogonID = '+ltrim(@AuditLogonID)+'
					Where	 EmployersID = '+ltrim(@EmployersID)

			Exec (@cmd)

			If @@Error != 0 OR @@RowCount <= 0
				GOTO RollbackTransaction
			If (@cmd is Null) OR (@cmd = "")
				GOTO RollbackTransaction
				
			GOTO CommitandComplete
		END
	Else
		BEGIN
			Set @ReturnCode = -1
			GOTO ReturnResult
		END

	RollBackTransaction:
		Set @ReturnCode = 1
		Goto ReturnResult

	CommitandComplete:
		Set @ReturnCode = 0
		GOTO ReturnResult

	ReturnResult:
END	





GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

**/

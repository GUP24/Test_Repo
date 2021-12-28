SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_M_EmployerInfoLabel]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_M_EmployerInfoLabel]

GO

Create Procedure stp_M_EmployerInfoLabel
	@EmployersID int,
	@LabelName varchar(50),
	@LabelValue varchar(50) = Null,
	@EmployerKey varchar(30) = Null,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@ReturnCode int Output
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 6/19/2002 
	Created By		: Yogesh P
	Description		: This Procedure midofies the Info Labels based on the DynamicColumns Configuration

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition

End Test Variable Definition **/

Declare @CampDBName varchar(50), @cmd varchar(2000), @Str1 varchar(50), @cmd1 nvarchar(700), @paramdef nvarchar(100)
Declare @RowCount int, @DeleteCount int
Set @Str1 = 'Null'
Set @ReturnCode = 1

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output

	If @CampDBName ! = ""
		BEGIN
			Set @cmd1 = N''+' Select @RowCount =  count(*) from '+Ltrim(@CampDBName)+'.dbo.EmployerInfoLabel Where EmployersID = '+ltrim(@EmployersID)+''
			Set @paramdef = N' @RowCount int Output '
			Exec sp_executesql @cmd1,@paramdef,@RowCount Output

			Set @cmd1 = ""
			Set @paramdef  = ""

			If @RowCount = 0
				BEGIN
					Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.EmployerInfoLabel
							(EmployersID,'+ltrim(@LabelName)+',EmployerKey,AuditLogonID)
							Values ('+ltrim(@EmployersID)+','+isnull('"'+ltrim(@LabelValue)+'"',@Str1)+','+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+','+ltrim(@AuditLogonID)+' )'

					Exec (@cmd)
					If @@Error != 0  OR @@RowCount <= 0 
						GOTO RollbackTransaction
					If (@cmd is Null) OR (@cmd = "")
						GOTO RollbackTransaction
				END
			Else If @RowCount > 0
				BEGIN
					Set @cmd = ' Update '+ltrim(@CampDBName)+'.dbo.EmployerInfoLabel
							Set '+ltrim(@LabelName)+' =  '+isnull('"'+ltrim(@LabelValue)+'"',@Str1)+', 
								EmployerKey = '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',
								AuditLogonID = '+ltrim(@AuditLogonID)+'
							Where EmployersID = '+ltrim(@EmployersID)
					Exec (@cmd)
					If @@Error != 0  OR @@RowCount <= 0 
						GOTO RollbackTransaction
					If (@cmd is Null) OR (@cmd = "")
						GOTO RollbackTransaction

					Set @cmd = ""

					If @LabelValue is NULL OR @LabelValue = ""
						BEGIN
							Set @cmd1 = N''+' Select @DeleteCount  =  Count(*) from '+ltrim(@CampDBName)+'.dbo.EmployerInfoLabel Where
									EmployersID = '+ltrim(@EmployersID)+' and InfoField1Label is Null	and InfoField2Label is Null
									and InfoField3Label is Null and InfoField4Label is Null and InfoField5Label is Null and InfoField6Label is Null
									and InfoField7Label is Null and InfoField8Label is Null'+''
							Set @paramdef = N' @DeleteCount int Output '
							Exec sp_executesql @cmd1, @paramdef, @DeleteCount Output

							If @DeleteCount > 0
								BEGIN
									Set @cmd = 'Delete from '+ltrim(@CampDBName)+'.dbo.EmployerInfoLabel Where EmployersID = '+ltrim(@EmployersID)
									Exec (@cmd)
									If @@Error != 0  OR @@RowCount <= 0 
										GOTO RollbackTransaction
									If (@cmd is Null) OR (@cmd = "")
										GOTO RollbackTransaction
								END		
						END				
				END
				Goto CommitandComplete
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

ReturnResult:
END	

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

Grant Execute on stp_M_EmployerInfoLabel to configuser
GO
 

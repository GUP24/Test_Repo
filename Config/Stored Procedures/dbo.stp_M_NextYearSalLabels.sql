SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_M_NextYearSalLabels    Script Date: 6/5/2002 2:49:21 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_M_NextYearSalLabels]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_M_NextYearSalLabels]
GO

/****** Object:  Stored Procedure dbo.stp_M_NextYearSalLabels    Script Date: 05/01/2002 3:10:10 PM ******/
CREATE Procedure stp_M_NextYearSalLabels
	@EmployersID int,@LabelName varchar(50),@LabelValue varchar(50) = Null,@EmployerKey varchar(30) = Null,
	@AuditLogonID int,@CNFServerInfoID int,@ReturnCode int Output
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/7/2002
	Created By			: Yogesh P
	Description			: This Procedure decides whether to Update/Insert data in the NextYearSallabels

	Modification Date	: 3/24/2002
	Modified By			: Yogesh P
	Description			: This procedure now also handles the Products to SalaryLabel link 
**/

/** Test Variable Definition
End Test Variable Definition **/

Declare @CampDBName varchar(50), @cmd varchar(2000), @Str1 varchar(50), @cmd1 nvarchar(700), @paramdef nvarchar(100)
Declare @RowCount int, @DeleteCount int,@ProductsSalCount int
Set @Str1 = 'Null'
Set @ReturnCode = 1

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	If @CampDBName ! = ""
		BEGIN
			Set @cmd1 = N''+' Select @RowCount =  count(*) from '+ltrim(@CampDBName)+'.dbo.NextYearSalLabels Where EmployersID = '+ltrim(@EmployersID)+''
			Set @paramdef = N' @RowCount int Output '
			Exec sp_executesql @cmd1, @paramdef, @RowCount Output

			Set @cmd1 = ""
			Set @paramdef = ""

			If @RowCount <= 0
				BEGIN
					Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.NextYearSalLabels
						(EmployersID,'+ltrim(@LabelName)+',EmployerKey,AuditLogonID)
						Values('+ltrim(@EmployersID)+',"'+ltrim(@LabelValue)+'",'+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+','+ltrim(@AuditLogonID)+' )'
					Exec (@cmd)
					If @@Error != 0  OR @@RowCount <= 0 
						GOTO RollbackTransaction
					If (@cmd is Null) OR (@cmd = "")
						GOTO RollbackTransaction

				END
			Else
				BEGIN
					/* This Code is commented as this validation is now performed at the main procedure.*/
					/*Set @cmd1 = N''+'Select @ProductsSalCount = count(*) from '+ltrim(@CampDBName)+'.dbo.NextYearProducts Where 
												EmployersID = '+ltrim(@EmployersID)+' and 
												"'+ltrim(@LabelName)+'" = 	Case SalaryTypesID When 1 then "Salary1Label" 
																										When 2 then "Salary2Label"
																										When 3 then "Salary3Label"
																										When 4 then "Salary4Label"
																										When 5 then "Salary5Label"
																										When 6 then "Salary6Label"
																										When 7 then "Salary7Label" 
																										Else "" End '+''
					Set @paramdef = N' @ProductsSalCount int Output '
					Exec sp_executesql @cmd1,@paramdef,@ProductsSalCount Output

					Set @cmd1 = ""
					Set @paramdef = ""
					
					If @ProductsSalCount > 0 and (@LabelValue is NULL or @LabelValue = "")
						BEGIN
							Set @ReturnCode = 2
							GOTO ReturnResult
						END*/
						
					Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.NextYearSalLabels	Set 	'+ltrim(@LabelName)+' = '+isnull('"'+ltrim(@LabelValue)+'"',@Str1)+',
								EmployerKey = '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',AuditLogonID = '+ltrim(@AuditLogonID)+'		Where EmployersID = '+ltrim(@EmployersID)
					Exec (@cmd)
					If @@Error != 0  OR @@RowCount <= 0 
						GOTO RollbackTransaction
					If (@cmd is Null) OR (@cmd = "")
						GOTO RollbackTransaction

					Set @cmd = ""

					Set @cmd1 = N''+' Select @DeleteCount =  count(*) from '+ltrim(@CampDBName)+'.dbo.NextYearSalLabels
								Where EmployersID = '+ltrim(@EmployersID)+' and Salary1Label is NULL and Salary2Label is NULL
								and Salary3Label is NULL and Salary4Label is NULL and Salary5Label is NULL and Salary6Label is NULL
								and Salary7Label is NULL '+''
					Set @paramdef = N' @DeleteCount int Output '
					Exec sp_executesql @cmd1, @paramdef, @DeleteCount Output

					If @DeleteCount  > 0
						BEGIN
							Set @cmd = 'Delete from '+ltrim(@CampDBName)+'.dbo.NextYearSalLabels Where EmployersID = '+ltrim(@EmployersID)
							Exec (@cmd)
							If @@Error != 0  OR @@RowCount <= 0 
								GOTO RollbackTransaction
							If (@cmd is Null) OR (@cmd = "")
								GOTO RollbackTransaction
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
Grant Execute on stp_M_NextYearSalLabels to configuser
GO
 

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_D_CNFDynamicColumns]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_D_CNFDynamicColumns]

GO

Create Procedure stp_D_CNFDynamicColumns
	@CNFeeDynamicColumnsID int,@CNFEmployersID int,@EmployerKey varchar(30) = NULL,
	@AuditLogonID int,@CNFServerInfoID int,@ReturnCode int Output
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 6/20/2002
	Created By		: Yogesh P
	Description		: This procedure deletes a specific dynamic configuration for an Employer

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition

End Test Variable Definition **/

Declare @CampDBName varchar(50), @cmd varchar(2000), @Str1 varchar(50), @cmd1 nvarchar(500), @paramdef nvarchar(100)
Declare @DeleteCount int,@CNFCaption varchar(50),@CNFDynamicColumnsLabel varchar(50), @CNFLabelTypeFlag tinyint, @CNFCurrentYearFlag tinyint, @LabelReturnCode int
Declare @ProductTableName varchar(50),@ProductSSalCount int
Declare @TransactionName varchar(50)
Declare @ConfigStatusID int, @RequiredFlag tinyint, @eeDynamicTablesID int
Declare @ConfigDBName varchar(50)

Set @Str1 = 'Null'
Set @ReturnCode = 1
Set @CNFCaption = Null

Set @TransactionName = object_name(@@ProcID)
BEGIN
	SET NOCOUNT ON
	SET XACT_ABORT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output
	Exec stp_S_ConfigDatabaseName @CNFServerInfoID, @ConfigDBName output
	
	If @CampDBName ! = ""
		BEGIN
		/* This code verifies whether the data has any dependencies in any other tables in Campus */
					Select @CNFDynamicColumnsLabel = CNFDynamicColumnsLabel,@CNFCurrentYearFlag = CNFCurrentYearFlag,@CNFLabelTypeFlag = CNFLabelTypeFlag
							from CNF_EmployerLabels Where CNFeeDynamicColumnsID = ltrim(@CNFeeDynamicColumnsID)
						
						If @CNFLabelTypeFlag = 1
							BEGIN
								If @CNFCurrentYearFlag = 0
									Set @ProductTableName = 'Products'
								Else If @CNFCurrentYearFlag = 1
									Set @ProductTableName = 'NextYearProducts'
									
									/* This is for both CY and NY Year whichever is applicable*/
									Set @cmd1 = N''+'Select @ProductsSalCount =  count(*) from '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductTableName)+'  Where	EmployersID = '+ltrim(@CNFEmployersID)+' and 
									"'+ltrim(@CNFDynamicColumnsLabel)+'" = 	Case SalaryTypesID When 1 then "Salary1Label" When 2 then "Salary2Label"	When 3 then "Salary3Label" 	When 4 then "Salary4Label"
									When 5 then "Salary5Label"		When 6 then "Salary6Label"		When 7 then "Salary7Label" Else "" End '+''
									Set @paramdef = N' @ProductsSalCount int Output '
									Exec sp_executesql @cmd1,@paramdef,@ProductsSalCount Output
									
									If @ProductsSalCount > 0 
										BEGIN
											Set @ReturnCode = 2
											GOTO ReturnResult
										END
							END
		/*Start of Transaction */
			BEGIN TRANSACTION @TransactionName							
			
			Set @cmd =  'Delete from '+ltrim(@ConfigDBName)+'.dbo.CNF_DynamicColumns Where CNFeeDynamicColumnsID = '+ltrim(@CNFeeDynamicColumnsID)+'  and CNFEmployersID = '+ltrim(@CNFEmployersID)
			
			Exec (@cmd)
			If @@Error <> 0 
				GOTO RollbackTransaction

			Set @cmd1 = N''+' Select @DeleteCount  =  count(*) from '+ltrim(@CampDBName)+'.dbo.DynamicColumns 
				Where eeDynamicColumnsID = '+ltrim(@CNFeeDynamicColumnsID)+' and EmployersID = '+ltrim(@CNFEmployersID)
			Set @paramdef = N' @DeleteCount int Output '
			Exec sp_executesql @cmd1,@paramdef,@DeleteCount Output

			If @DeleteCount  > 0
				BEGIN
					Set @cmd = 'Delete from '+ltrim(@CampDBName)+'.dbo.DynamicColumns Where eeDynamicColumnsID = '+ltrim(@CNFeeDynamicColumnsID)+' and 
						EmployersID = '+ltrim(@CNFEmployersID)
					Exec (@cmd)
					If @@Error != 0  OR @@RowCount <= 0 
						GOTO RollbackTransaction
					If (@cmd is Null) OR (@cmd = "")
						GOTO RollbackTransaction
				END
			
			Set @cmd1 = N''+' Select @RequiredFlag  = RequiredFlag, @eeDynamicTablesID= eeDynamicTablesID from  '+ltrim(@CampDBName)+'.dbo.eeDynamicColumns eed 
			Where eed.eeDynamicColumnsID = '+ltrim(@CNFeeDynamicColumnsID)
			Set @paramdef = N' @RequiredFlag tinyint Output,@eeDynamicTablesID int Output '
			Exec sp_executesql @cmd1,@paramdef,@RequiredFlag Output,@eeDynamicTablesID Output
			
			If @RequiredFlag = 1
				BEGIN
					Set @cmd1 = N''+' Select @ConfigStatusID = CNFConfigStatusID from CNF_ClientSetupInfo Where CNFClientID = 
					(Select convert(int,ConfigID) from '+ltrim(@CampDBName)+'.dbo.Employers Where EmployersID = '+ltrim(@CNFEmployersID)+')'
					Set @paramdef = N' @ConfigStatusID int Output '
					Exec sp_executesql @cmd1,@paramdef,@ConfigStatusID Output
					
					Set @cmd = 'Update CNF_ClientSetupInfo Set CNFConfigStatusID = Case '+ltrim(@ConfigStatusID)+' When 2 Then 1 When 
					3 Then 1 When 4 Then Case '+ltrim(@eeDynamicTablesID)+' When 1 then 3 When 2 Then 2 End Else 1 End Where
					CNFClientID = (Select convert(int,ConfigID) from '+ltrim(@CampDBName)+'.dbo.Employers Where EmployersID = '+ltrim(@CNFEmployersID)+')'
					Exec (@cmd)
					If @@Error != 0 
						GOTO RollbackTransaction
				END
			/* Any Changes done to the DynamicColumns Labels related to the Salary\Org\OrgDate\InfoField are reflected in
			 in the Employers configuration */
			If (Exists(Select * from CNF_EmployerLabels Where CNFeeDynamicColumnsID = ltrim(@CNFeeDynamicColumnsID)))			
				BEGIN
/*					Select @CNFDynamicColumnsLabel = CNFDynamicColumnsLabel,@CNFCurrentYearFlag = CNFCurrentYearFlag,@CNFLabelTypeFlag = CNFLabelTypeFlag
							from CNF_EmployerLabels Where CNFeeDynamicColumnsID = ltrim(@CNFeeDynamicColumnsID)*/
					/* This is for Org Label*/
					If @CNFLabelTypeFlag = 2 
						Exec stp_M_EmployerOrgLabel 	@CNFEmployersID,@CNFDynamicColumnsLabel,@CNFCaption,@EmployerKey,
										@AuditLogonID,@CNFServerInfoID,@LabelReturnCode Output
					/* This is for Org Date Label */
					Else If @CNFLabelTypeFlag = 3
						Exec stp_M_EmployerOrgDateLabel	@CNFEmployersID,@CNFDynamicColumnsLabel,@CNFCaption,@EmployerKey,
											@AuditLogonID,@CNFServerInfoID,@LabelReturnCode Output
					/* This is for Info Label*/
					Else If @CNFLabelTypeFlag = 4
						Exec stp_M_EmployerInfoLabel	@CNFEmployersID,@CNFDynamicColumnsLabel,@CNFCaption,@EmployerKey,
										@AuditLogonID,@CNFServerInfoID,@LabelReturnCode Output
					/* This is for Salary Label */
					Else If @CNFLabelTypeFlag = 1
						BEGIN
							If @CNFCurrentYearFlag = 0 
								Exec stp_M_EmployerSalaryLabel	@CNFEmployersID,@CNFDynamicColumnsLabel,@CNFCaption,@EmployerKey,
													@AuditLogonID,@CNFServerInfoID,@LabelReturnCode Output
							Else If @CNFCurrentYearFlag = 1
								Exec stp_M_NextYearSalLabels		@CNFEmployersID,@CNFDynamicColumnsLabel,@CNFCaption,@EmployerKey,
													@AuditLogonID,@CNFServerInfoID,@LabelReturnCode Output
						END

					If @LabelReturnCode  != 0 
						GOTO RollbackTransaction
				END
			Goto CommitandComplete
		END
	Else
		BEGIN
			Set @ReturnCode = -1
			GOTO ReturnResult
		END
		
RollBackTransaction:
If @@TranCount > 0
	ROLLBACK TRANSACTION @TransactionName
	Set @ReturnCode = 1
	Goto ReturnResult
CommitandComplete:
	If @@Trancount > 0
		COMMIT TRANSACTION @TransactionName
	Set @ReturnCode = 0
ReturnResult:
END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_D_CNFDynamicColumns to configuser
GO
 

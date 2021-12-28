SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_U_CNFDynamicColumns]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_U_CNFDynamicColumns]
GO
Create Procedure stp_U_CNFDynamicColumns
	@CNFeeDynamicColumnsID int,
	@CNFEmployersID int,
	@CNFCaption varchar(50),
	@CNFColumnOrder tinyint,
	@CNFValidatedByASP tinyint = 0,
	@EmployerKey varchar(30) = Null,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@ReturnCode int Output
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 6/20/2002
	Created By		: Yogesh P
	Description		: This procedure updates the dynamic configuration avalilable in Campus

	Modification Date	: 2/27/2003
	Modified By		: yogesh
	Description		:  In case the RequiredFlag = 1 Then the ValidatedByASP = 1

	Modification Date	: 3/14/2003
	Modified By		: yogesh
	Description		:	in case the caption is updated then the rows omn the OrgFieldsValues table of campus should also be updated
**/

/** Test Variable Definition

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @TransactionName varchar(50)
Declare @CNFDynamicColumnsLabel varchar(50), @CNFLabelTypeFlag tinyint, @CNFCurrentYearFlag tinyint, @LabelReturnCode int
Declare @RowCount int, @PreLabelName varchar(50),@OrgValueCount int
Declare @ConfigDBName varchar(50)
/** 2/27/2003 START**/ Declare @RequiredFlag tinyint /** 2/27/2003 END**/
Set @Str1 = 'Null'
Set @ReturnCode = 1
Set @TransactionName = object_name(@@ProcID)

BEGIN
	SET NOCOUNT ON
	SET XACT_ABORT ON

	Exec stp_S_CampusDatabaseName @CNFServerInfoID , @CampDBName output
	Exec stp_S_ConfigDatabaseName @CNFServerInfoID , @ConfigDBName output
	
	If @CampDBName != ""
		BEGIN
			BEGIN TRANSACTION @TransactionName
			
			
			/** 2/27/2003 START **/
			Set @cmd1 = N''+' Select @RequiredFlag = @RequiredFlag from '+ltrim(@CampDBName)+'.dbo.eeDynamicColumns 
								Where eeDynamicColumnsID = '+ltrim(@CNFeeDynamicColumnsID)
			Set @paramdef = N' @RequiredFlag tinyint Output '
			Exec sp_executesql @cmd1, @paramdef, @RequiredFlag Output

			If @RequiredFlag = 1
				Set @CNFValidatedByASP = 1
			/** 2/27/2003 END**/

			/** 3/14/2003  START **/
			Select @PreLabelName = CNFCaption from CNF_DynamicColumns Where
			CNFeeDynamicColumnsID = ltrim(@CNFeeDynamicColumnsID) and CNFEmployersID  = ltrim(@CNFEmployersID)
			/** 3/14/2003 END **/
			
			/** Changed Code to handle string concatenations **/
			Set @cmd = 'Update '+ltrim(@ConfigDBName)+'.dbo.CNF_DynamicColumns Set CNFCaption =	  "'+ltrim(@CNFCaption)+'" ,
			CNFColumnOrder = '+ ltrim(@CNFColumnOrder)+',CNFValidatedByASP = '+isnull(ltrim(str(@CNFValidatedByASP)),0)+',
			CNFEmployerKey =  '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+', AuditLogonID = '+ltrim(@AuditLogonID)+'
			Where CNFEmployersID = '+ltrim(@CNFEmployersID)+' and CNFeeDynamicColumnsID = '+ltrim(@CNFeeDynamicColumnsID)

			Exec (@cmd)
			If @@Error <> 0 OR @@RowCount <= 0
				GOTO RollbackTransaction				

			Set @cmd1 = N''+' Select @RowCount = count(*) from '+ltrim(@CampDBName)+'.dbo.DynamicColumns Where eeDynamicColumnsID = '+ltrim(@CNFeeDynamicColumnsID)+' and EmployersID = '+ltrim(@CNFEmployersID)+''
			Set @paramdef = N' @RowCount int Output '
			Exec sp_executesql @cmd1,@paramdef,@RowCount Output
			
			If @RowCount > 0
				BEGIN
					Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.DynamicColumns	Set Caption = "'+ltrim(@CNFCaption)+'",
					ColumnOrder = '+ltrim(@CNFColumnOrder)+',ValidatedByASP = '+isnull(ltrim(str(@CNFValidatedByASP)),0)+',
					EmployerKey = '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',AuditLogonID = '+ltrim(@AuditLogonID)+'
					Where eeDynamicColumnsID = '+ltrim(@CNFeeDynamicColumnsID)+' and EmployersID= '+ltrim(@CNFEmployersID)
					Exec (@cmd)
					If @@Error != 0 OR @@RowCount <= 0
						GOTO RollbackTransaction
					If (@cmd is Null) OR (@cmd = "")
						GOTO RollbackTransaction
				END

			If (Exists(Select * from CNF_EmployerLabels Where CNFeeDynamicColumnsID = ltrim(@CNFeeDynamicColumnsID)))			
				BEGIN
					Select @CNFDynamicColumnsLabel = CNFDynamicColumnsLabel,@CNFCurrentYearFlag = CNFCurrentYearFlag,@CNFLabelTypeFlag = CNFLabelTypeFlag
							from CNF_EmployerLabels Where CNFeeDynamicColumnsID = ltrim(@CNFeeDynamicColumnsID)

					If @CNFLabelTypeFlag = 2 
						Exec stp_M_EmployerOrgLabel 	@CNFEmployersID,@CNFDynamicColumnsLabel,@CNFCaption,@EmployerKey,
										@AuditLogonID,@CNFServerInfoID,@LabelReturnCode Output
					Else If @CNFLabelTypeFlag = 3
						Exec stp_M_EmployerOrgDateLabel	@CNFEmployersID,@CNFDynamicColumnsLabel,@CNFCaption,@EmployerKey,
											@AuditLogonID,@CNFServerInfoID,@LabelReturnCode Output
					Else If @CNFLabelTypeFlag = 4
						Exec stp_M_EmployerInfoLabel	@CNFEmployersID,@CNFDynamicColumnsLabel,@CNFCaption,@EmployerKey,
										@AuditLogonID,@CNFServerInfoID,@LabelReturnCode Output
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
				
				/** 3/14/2003 START **/
				If @PreLabelName != @CNFCaption
					BEGIN
						Set @cmd1 = N''+' Select @OrgValueCount = count(*) from '+ltrim(@CampDBName)+'.dbo.OrgFieldsValues Where
						EmployersID = '+ltrim(@CNFEmployersID)+' and OrgFieldLabel = "'+ltrim(@PreLabelName)+'"'
						Set @paramdef = N' @OrgValueCount int Output '
						Exec sp_executesql @cmd1,@paramdef,@OrgValueCount Output
						
						If @OrgValueCount  > 0
							BEGIN
								Set @cmd = ' Update '+ltrim(@CampDBName)+'.dbo.OrgFieldsValues
									Set OrgFieldLabel = "'+ltrim(@CNFCaption)+'",AuditLogonID = '+ltrim(@AuditLogonID)+' 
									Where EmployersID = '+ltrim(@CNFEmployersID)+' and OrgFieldLabel = "'+ltrim(@PreLabelName)+'"'
								Exec (@cmd)

								If @@Error != 0
									GOTO RollbackTransaction
							END
					END
				/** 3/14/2003 END **/			
			GOTO CommitandComplete
		END
	Else
		BEGIN
			Set @ReturnCode = -1
			GOTO ReturnResult
		END

RollBackTransaction:
	If @@Trancount > 0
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
Grant Execute on stp_U_CNFDynamicColumns to configuser
GO


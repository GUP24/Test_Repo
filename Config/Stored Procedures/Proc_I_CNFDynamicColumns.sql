SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_I_CNFDynamicColumns]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_I_CNFDynamicColumns]

GO

Create Procedure stp_I_CNFDynamicColumns
	@CNFeeDynamicColumnsID int,@CNFEmployersID int,@CNFCaption varchar(50),@CNFColumnOrder tinyint,
	@CNFValidatedByASP tinyint = 0,@EmployerKey varchar(30) = Null,@AuditLogonID int,@CNFServerInfoID int,@ReturnCode int Output
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 6/19/2002
	Created By		: Yogesh P
	Description		: This procedure creates a record to store the dynamic configuration temporarilybefore moving information in the Campus database

	Modification Date	: 2/27/2003
	Modified By		: Yogesh P
	Description		: In case the eeDynamicColumnsID has RequiredFlag = 1 Then the ValidatedByASP  = 1
**/

/** Test Variable Definition

End Test Variable Definition **/

Declare @CampDBName varchar(50), @cmd varchar(2000), @Str1 varchar(50), @cmd1 nvarchar(500), @paramdef nvarchar(100),@eeTablesID int 
Declare @CNFDynamicColumnsLabel varchar(50), @CNFLabelTypeFlag tinyint, @CNFCurrentYearFlag tinyint, @LabelReturnCode int
Declare @ConfigDBName varchar(50)
/** 2/27/2003 START**/ Declare @RequiredFlag tinyint /** 2/27/2003 END**/
Set @Str1 = 'Null'
Set @ReturnCode = 1

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output
	Exec stp_S_ConfigDatabaseName @CNFServerInfoID, @ConfigDBName output
	If @CampDBName ! = ""
		BEGIN
			/** 2/27/2003 START **/
			Set @cmd1 = N''+' Select @RequiredFlag = @RequiredFlag, @eeTablesID =  eeDynamicTablesID from '+ltrim(@CampDBName)+'.dbo.eeDynamicColumns 
								Where eeDynamicColumnsID = '+ltrim(@CNFeeDynamicColumnsID)
			Set @paramdef = N' @RequiredFlag tinyint Output,@eeTablesID int Output '
			Exec sp_executesql @cmd1, @paramdef, @RequiredFlag Output,@eeTablesID Output
			
			If @RequiredFlag = 1
				Set @CNFValidatedByASP = 1
			/** 2/27/2003 END**/
			
			Set @cmd = 'Insert into '+ltrim(@ConfigDBName)+'.dbo.CNF_DynamicColumns
						(CNFeeDynamicColumnsID,CNFEmployersID,CNFCaption,CNFColumnOrder,
						CNFeeTableID,CNFValidatedByASP,CNFEmployerKey,AuditLogonID)
						Values('+ltrim(@CNFeeDynamicColumnsID)+','+ltrim(@CNFEmployersID)+', "'+ltrim(@CNFCaption)+'",'+ltrim(@CNFColumnOrder)+',
						'+ltrim(@eeTablesID)+','+isnull(ltrim(str(@CNFValidatedByASP)),0)+','+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+','+ltrim(@AuditLogonID)+' )'
			Exec (@cmd)
			If @@Error != 0  OR @@RowCount <= 0 
				GOTO RollbackTransaction
			If (@cmd is Null) OR (@cmd = "")
				GOTO RollbackTransaction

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
	GOTO ReturnResult

ReturnResult:
END	

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_I_CNFDynamicColumns to configuser
GO
 


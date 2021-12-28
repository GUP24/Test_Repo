SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_U_DynamicColumns    Script Date: 6/5/2002 2:49:25 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_U_DynamicColumns]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_U_DynamicColumns]
GO
/********************************************** NOT IN USE**********************************************/

/****** Object:  Stored Procedure dbo.stp_U_DynamicColumns    Script Date: 05/01/2002 3:09:17 PM ******/
/**
Create Procedure stp_U_DynamicColumns
	@eeDynamicColumnsID int,
	@EmployersID int,
	@Caption varchar(50),
	@ColumnOrder tinyint = Null,
	@ForPersonViewable tinyint = 1,
	@ForPersonHidden tinyint = 0,
	@ForPersonUpdatable tinyint = 1,
	@ForManagerViewable tinyint = 1,
	@ForManagerHidden tinyint = 0,
	@ForManagerUpdatable tinyint = 1,
	@ForManagerInsertable tinyint = Null,
	@ValidatedByASP tinyint = 0,
	@AuditLogonID int,
	@EmployerKey varchar(30) = Null,
	@CNFServerInfoID int,
	@ReturnCode int Output

as


	*********COMMENT INFORMATION*******
	Creation Date 		:  3/7/2002
	Created By		: Yogesh P
	Description		: This Procedure updates the DynamcColumns data.

	Modification Date	:
	Modified By		:
	Description		:


 Test Variable Definition

End Test Variable Definition 

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @CNFDynamicColumnsLabel varchar(50)
Declare @CNFCurrentYearFlag int
Declare @RetVal int

Set @Str1 = 'Null'
Set @ReturnCode = 1

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID , @CampDBName output

	If @CampDBName != ""
		BEGIN
		
			Set @cmd = 'Update  '+ltrim(@CampDBName)+'.dbo.DynamicColumns 
					Set	Caption = '+isnull('"'+ltrim(@Caption)+'"',@Str1)+',
						ColumnOrder = '+ltrim(@ColumnOrder)+',	 
						ForPersonViewable = '+isnull(str(ltrim(@ForPersonViewable)),1)+',
						ForPersonHidden = '+isnull(str(ltrim(@ForPersonHidden)),0)+',
						ForPersonUpdateable = '+isnull(str(ltrim(@ForPersonUpdatable)),1)+',
						ForManagerViewable = '+isnull(str(ltrim(@ForManagerViewable)),1)+',  
						ForManagerHidden  = '+isnull(str(ltrim(@ForManagerHidden)),0)+',
						ForManagerUpdateable = '+isnull(str(ltrim(@ForManagerUpdatable)),1)+',
						ForManagerInsertable = '+isnull(str(ltrim(@ForManagerInsertable)),@Str1)+',	
						ValidatedByASP = '+isnull(str(ltrim(@ValidatedByASP)),0)+',
						EmployerKey = '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',
						AuditLogonID = '+ltrim(@AuditLogonID)+'
					Where EmployersID = '+ltrim(@EmployersID)+' and eeDynamicColumnsID = '+ltrim(@eeDynamicColumnsID)

			Exec (@cmd)

			If @@Error != 0 OR @@RowCount <= 0
				GOTO RollbackTransaction
			If (@cmd is Null) OR (@cmd = "")
				GOTO RollbackTransaction

			if(exists (Select * from CNF_DynamicColumns Where CNFeeDynamicColumnsID = @eeDynamicColumnsID))
				BEGIN
					Select @CNFDynamicColumnsLabel = CNFDynamicColumnsLabel,  @CNFCurrentYearFlag = CNFCurrentYearFlag from CNF_DynamicColumns 
						Where CNFeeDynamicColumnsID = @eeDynamicColumnsID

					If Not (@CNFDynamicColumnsLabel is NULL) 
						If @CNFCurrentYearFlag = 0
							Exec stp_U_EmployerDynamicColumns 	@EmployersID,@CNFDynamicColumnsLabel,@Caption,
													@AuditLogonID,@CNFServerInfoID,@RetVal Output
						Else if @CNFCurrentYearFlag = 1
							Exec stp_M_NextYearSalLabels 	@EmployersID,@CNFDynamicColumnsLabel,@Caption,
												@EmployerKey,@AuditLogonID,@CNFServerInfoID,@RetVal Output
					Else
						Set @RetVal = 1
				END
			Else
				Set @RetVal = -1
				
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
		if (@RetVal IN (0,-1))
			Set @ReturnCode = 0
		else if @RetVal = 1
			Set @ReturnCode = 3
		GOTO ReturnResult

	ReturnResult:
END	




GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
**/

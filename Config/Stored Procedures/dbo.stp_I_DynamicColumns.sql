SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_I_DynamicColumns    Script Date: 6/5/2002 2:49:20 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_I_DynamicColumns]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_I_DynamicColumns]
GO
/*************************************NOT IN USE****************************************************/

/****** Object:  Stored Procedure dbo.stp_I_DynamicColumns    Script Date: 05/01/2002 3:06:56 PM ******/
/**
CREATE Procedure stp_I_DynamicColumns
	@eeDynamicColumnsID int,
	@EmployersID int,
	@Caption varchar(50),
	@ColumnOrder tinyint = Null,
	@ForViewableFlag  tinyint = 1,
	@ForPersonHidden tinyint = 0,
	@ForPersonUpdatable tinyint = 1,
	@ForManagerViewable tinyint = 1,
	@ForManagerHidden tinyint = 0,
	@ForManagerUpdatable tinyint = 1,
	@ForManagerInsertable tinyint = 0,
	@ValidatedByASP tinyint = 0,
	@AuditLogonID int,
	@EmployerKey varchar(30) = Null,
	@CNFServerInfoID int,
	@ReturnCode int Output

as

	*********COMMENT INFORMATION*******
	Creation Date 		: 3/7/2002
	Created By		: Yogesh P
	Description		: This Procedure inserts a record in the dynamicColumns table

	Modification Date	:
	Modified By		:
	Description		:


 Test Variable Definition

End Test Variable Definition 

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @TableName varchar(50)
Declare @CNFDynamicColumnsLabel varchar(50)
Declare @CNFCurrentYearFlag int
Declare @RetVal int

Set @Str1 = 'Null'
Set @ReturnCode = 1


BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output

	If @CampDBName ! = ""
		BEGIN

			Set @cmd = 'Select @TableName = TableName from '+ltrim(@CampDBName)+'.dbo.eeDynamicTables 
						where eeDynamicTablesID = (Select eeDynamicTablesID from '+ltrim(@CampDBName)+'.dbo.eeDynamicColumns  
											where eeDynamicColumnsID = '+ltrim(@eeDynamicColumnsID)+')'
			
			Set @cmd1 = N''+ltrim(@cmd)+''
			Set @paramdef = N' @TableName varchar(50) Output'

			Exec sp_executesql @cmd1,@paramdef,@TableName Output

			Set @cmd = ""
			Set @cmd1 = ""
			Set @paramdef = ""

			Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.DynamicColumns 
					(eeDynamicColumnsID,EmployersID, Caption,TableName,ColumnOrder,ForPersonViewable,ForPersonHidden, 
					ForPersonUpdateable,	ForManagerViewable, ForManagerHidden, ForManagerUpdateable, ForManagerInsertable, 
					ValidatedByASP,EmployerKey,AuditLogonID )
					Values	('+ltrim(@eeDynamicColumnsID)+','+ltrim(@EmployersID)+','+isnull('"'+ltrim(@Caption)+'"',@Str1)+',
					'+isnull('"'+ltrim(@TableName)+'"',@Str1)+','+ltrim(@ColumnOrder)+','+isnull(ltrim(str(@ForPersonViewable)),1)+',
					'+isnull(ltrim(str(@ForPersonHidden)),0)+','+isnull(ltrim(str(@ForPersonUpdatable)),1)+','+isnull(ltrim(str(@ForManagerViewable)),1)+',
					'+isnull(ltrim(str(@ForManagerHidden)),0)+','+isnull(ltrim(str(@ForManagerUpdatable)),1)+','+isnull(ltrim(str(@ForManagerInsertable)),0)+',	
					'+isnull(ltrim(str(@ValidatedByASP)),0)+','+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+','+ltrim(@AuditLogonID)+' )'
	

			Exec (@cmd)

			If @@Error != 0  OR @@RowCount <= 0 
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

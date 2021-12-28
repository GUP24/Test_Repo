SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_U_AgeReduceValues    Script Date: 6/5/2002 2:49:25 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_U_AgeReduceValues]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_U_AgeReduceValues]
GO
/****** Object:  Stored Procedure dbo.stp_U_AgeReduceValues    Script Date: 05/01/2002 3:09:17 PM ******/
Create Procedure stp_U_AgeReduceValues
	@AgeRecordID int = NULL,
	@AgeReduceRulesID int,
	@Age int,
	@EmployersID int,
	@PercentReduce decimal(18,8) = 0,
	@eeCoverageLevelsID int = 0,
	@EmployerKey varchar(30) = Null,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@ReturnCode int Output
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/19/2002
	Created By		: Yogesh P
	Description		: This procedure updates an existing AgeReduceValue

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(1500)
Declare @paramdef nvarchar(100)
Declare @ProductTypeID int

Set @Str1 = 'Null'
Set @ReturnCode = 1

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID , @CampDBName output

	
	If @CampDBName != ""
		BEGIN
			Set @cmd1 =  N''+'Select @ProductTypeID = Case (Select count(*)  from '+ltrim(@CampDBName)+'.dbo.Products p INNER JOIN '+ltrim(@CampDBName)+'.dbo.AgeReduceRules arr ON  p.ProductsID = arr.ProductsID and arr.AgeReduceRulesID = '+ltrim(@AgeReduceRulesID)+' ) When 0 then
			(Select  eeProductTypeID  from '+ltrim(@CampDBName)+'.dbo.NextYearProducts p INNER JOIN '+ltrim(@CampDBName)+'.dbo.AgeReduceRules arr ON  p.ProductsID = arr.ProductsID and arr.AgeReduceRulesID = '+ltrim(@AgeReduceRulesID)+' )
			Else (Select  eeProductTypeID  from '+ltrim(@CampDBName)+'.dbo.Products p INNER JOIN '+ltrim(@CampDBName)+'.dbo.AgeReduceRules arr ON  p.ProductsID = arr.ProductsID and arr.AgeReduceRulesID = '+ltrim(@AgeReduceRulesID)+' )  End'+''
			Set @paramdef = N' @ProductTypeID int Output '
			Exec sp_executesql @cmd1,@paramdef,@ProductTypeID Output
			
			If @ProductTypeID NOT IN (2,4)
				Set @eeCoverageLevelsID = 0
		
			Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.AgeReduceValues
			Set	Age = '+ltrim(@Age)+',	PercentReduce = '+isnull(ltrim(@PercentReduce),0)+',
			eeCoverageLevelsID = '+isnull(ltrim(str(@eeCoverageLevelsID)),0)+',	EmployerKey = '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',				
			AuditLogonID = '+ltrim(@AuditLogonID)+'	Where	AgeRecordID = '+ltrim(@AgeRecordID)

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
	ReturnResult:
END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_U_AgeReduceValues to configuser
GO
 


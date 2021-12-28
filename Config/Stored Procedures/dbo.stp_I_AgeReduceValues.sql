SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_I_AgeReduceValues    Script Date: 6/5/2002 2:49:20 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_I_AgeReduceValues]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_I_AgeReduceValues]
GO
/****** Object:  Stored Procedure dbo.stp_I_AgeReduceValues    Script Date: 05/01/2002 3:06:55 PM ******/
Create Procedure stp_I_AgeReduceValues
	@AgeRecordID int = NULL,
	@AgeReduceRulesID int,
	@Age int,
	@EmployersID int,
	@PercentReduce decimal(18,8) = 0,
	@eeCoverageLevelsID int = 0,
	@EmployerKey varchar(30) = Null,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@ReturnCode int Output,
	@NewID int Output
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/18/2002
	Created By		: Yogesh P
	Description		: This procedure creates a New AgeReduce value for the specific AgeReduceRule

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
DECLARE	@AgeRecordID int 
DECLARE	@AgeReduceRulesID int
DECLARE	@Age int
DECLARE	@EmployersID int
DECLARE	@PercentReduce float 
DECLARE	@eeCoverageLevelsID int
DECLARE	@EmployerKey varchar(30) 
DECLARE	@AuditLogonID int
DECLARE	@CNFServerInfoID int
DECLARE	@ReturnCode int
DECLARE	@NewID int 

Set @AgeReduceRulesID = 9
Set @Age = 1
Set @PercentReduce = 1.2
Set @eeCoverageLevelsID = 0
Set @EmployersID = 2
Set @AuditLogonID = 3333
Set @CNFServerInfoID = 1

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(1500)
Declare @paramdef nvarchar(100)
Declare @NewAgeRecordID int
Declare @ProductTypeID int

Set @Str1 = 'Null'
Set @ReturnCode = 1
Set @NewID = 0

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output

	If @CampDBName ! = ""
		BEGIN

			Set @cmd1 =  N''+'Select @ProductTypeID = Case (Select count(*)  from '+ltrim(@CampDBName)+'.dbo.Products p INNER JOIN '+ltrim(@CampDBName)+'.dbo.AgeReduceRules arr ON  p.ProductsID = arr.ProductsID and arr.AgeReduceRulesID = '+ltrim(@AgeReduceRulesID)+' ) When 0 then
				(Select  eeProductTypeID  from '+ltrim(@CampDBName)+'.dbo.NextYearProducts p INNER JOIN '+ltrim(@CampDBName)+'.dbo.AgeReduceRules arr ON  p.ProductsID = arr.ProductsID and arr.AgeReduceRulesID = '+ltrim(@AgeReduceRulesID)+' )
				Else (Select  eeProductTypeID from '+ltrim(@CampDBName)+'.dbo.Products p  INNER JOIN '+ltrim(@CampDBName)+'.dbo.AgeReduceRules arr ON p.ProductsID = arr.ProductsID and arr.EmployersID = p.EmployersID and arr.AgeReduceRulesID = '+ltrim(@AgeReduceRulesID)+' )  End'+''
			Set @paramdef = N' @ProductTypeID int Output '
			Exec sp_executesql @cmd1,@paramdef,@ProductTypeID Output
			
			If @ProductTypeID NOT IN (2,4)
				Set @eeCoverageLevelsID = 0
			
			Set @cmd1 = N''+'Select @NewAgeRecordID = isnull(max(AgeRecordID),0) + 1 from '+ltrim(@CampDBName)+'.dbo.AgeReduceValues'
			Set @paramdef = N' @NewAgeRecordID int Output '
			Exec sp_executesql @cmd1, @paramdef, @NewAgeRecordID Output

			Set @cmd = ""
			Set @paramdef = ""
			Set @cmd1 = ""

			If Not (@NewAgeRecordID is NULL OR @NewAgeRecordID = 0)			
				BEGIN
						Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.AgeReduceValues
						(AgeRecordID,AgeReduceRulesID,EmployersID,Age,PercentReduce,eeCoverageLevelsID,
						EmployerKey,AuditLogonID)  Values('+ltrim(@NewAgeRecordID)+','+ltrim(@AgeReduceRulesID)+','+ltrim(@EmployersID)+','+ltrim(@Age)+',
						'+isnull(ltrim(@PercentReduce),0)+','+isnull(ltrim(str(@eeCoverageLevelsID)),0)+','+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+','+ltrim(@AuditLogonID)+' )'
	
	--					print @cmd
						Exec (@cmd)
						If @@Error != 0  OR @@RowCount <= 0 
							GOTO RollbackTransaction
						If (@cmd is Null) OR (@cmd = "")
							GOTO RollbackTransaction
				
						Goto CommitandComplete
				END
			Else
				BEGIN
					Set @ReturnCode = -1
					Set @NewID = -1
					GOTO ReturnResult
				END
		END
	Else
		BEGIN
			Set @ReturnCode = -1
			Set @NewID = 0
			GOTO ReturnResult
		END
		
RollBackTransaction:
	Set @ReturnCode = 1
	Set @NewID = 0
	Goto ReturnResult
CommitandComplete:
	Set @ReturnCode = 0
	Set @NewID = @NewAgeRecordID
ReturnResult:
--	Select @ReturnCode
--	Select @NewID
END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
Grant Execute on stp_I_AgeReduceValues to configuser
GO
 


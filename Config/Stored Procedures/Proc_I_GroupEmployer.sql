SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

if exists (select * from sysobjects where id = object_id(N'[dbo].stp_I_GroupEmployer]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_I_GroupEmployer]

GO

Create Procedure stp_I_GroupEmployer
	@GroupEmployerID int = NULL,
	@GroupEmployerName varchar(50),
	@UseGroupEmployerLogoFlag tinyint = 0,
	@UseBALogoFlag tinyint = 0,
	@EmployerKey varchar(30) = Null,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@AdminEmailID varchar(50) = NULL,
	@AdminEmailName varchar(50)  = NULL,
	@ReturnCode int Output,
	@NewID int Output

WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 6/13/2002
	Created By		: Yogesh P
	Description		:This procedure creates a new group in the GroupEmployer table

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
DECLARE	@GroupEmployerID int
DECLARE	@GroupEmployerName varchar(50)
DECLARE	@UseGroupEmployerLogoFlag tinyint
DECLARE	@UseBALogoFlag tinyint
DECLARE	@EmployerKey varchar(30)
DECLARE	@AuditLogonID int
DECLARE	@CNFServerInfoID int
DECLARE	@ReturnCode int 
DECLARE	@NewID int 

Set @GroupEmployerName = "Development Group"
Set @UseBALogoFlag = 1
Set @UseGroupEmployerLogoFlag = 0
Set @AuditLogonID = 3
Set @CNFServerInfoID = 1

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @ConfigID varchar(50)
Declare @UniqueNameCount int

Set @Str1 = 'Null'
Set @ReturnCode = 1
Set @NewID = 0

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output

	If @CampDBName ! = ""
		BEGIN
			Set @cmd1 = N''+' Select @UniqueNameCount  = count(*) from '+ltrim(@CampDBName)+'.dbo.GroupEmployer Where GroupEmployerName ="'+ltrim(@GroupEmployerName)+'"'
			Set @paramdef = N' @UniqueNameCount int Output '
			Exec sp_executesql @cmd1,@paramdef,@UniqueNameCount Output
			
			Set @cmd1 = ""
			Set @paramdef = ""
			
			If @UniqueNameCount  = 0
				BEGIN
					Select @ConfigID = convert(varchar(50),CNFGroupID) from CNF_Logon Where CNFLogonID = ltrim(@AuditLogonID)

					If NOT (@ConfigID is NULL OR @ConfigID = "")
						BEGIN
							Set @cmd1 = N''+'Select @GroupEmployerID = isnull(max(GroupEmployerID),0) + 1 from '+ltrim(@CampDBName)+'.dbo.GroupEmployer'+''					
							Set @paramdef   = N' @GroupEmployerID int Output '
							Exec sp_executesql @cmd1,@paramdef,@GroupEmployerID Output
		--					print @cmd1
		--					Select 'GroupEmployerID', @GroupEmployerID

							If @GroupEmployerID > 0
								BEGIN
									Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.GroupEmployer
											(GroupEmployerID,GroupEmployerName,UseGroupEmployerLogoFlag,UseBALogoFlag,AdminEmailID,AdminEmailName,
											ConfigID,EmployerKey,AuditLogonID)
											Values('+ltrim(@GroupEmployerID)+',"'+ltrim(@GroupEmployerName)+'",'+isnull(ltrim(str(@UseGroupEmployerLogoFlag)),0)+',
											'+isnull(ltrim(str(@UseBALogoFlag)),0)+','+isnull('"'+ltrim(@AdminEmailID)+'"',@Str1)+','+isnull('"'+ltrim(@AdminEmailName)+'"',@Str1)+', 
											"'+ltrim(@ConfigID)+'",'+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+','+ltrim(@AuditLogonID)+' )'
			--						print @cmd
									Exec (@cmd)
									If @@Error != 0  OR @@RowCount <= 0 
										GOTO RollbackTransaction
									If (@cmd is Null) OR (@cmd = "")
										GOTO RollbackTransaction

									Goto CommitandComplete
								END
							Else
								GOTO RollbackTransaction
						END
					Else
						BEGIN
							Set @ReturnCode = 2
							Set @NewID = 0
							GOTO ReturnResult
						END
					END
				Else
					BEGIN
						Set @ReturnCode = 3
						Set @NewID = 0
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
	Set @NewID = @GroupEmployerID

ReturnResult:
--Select @ReturnCode
--Select @NewID
END	

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


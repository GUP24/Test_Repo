SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_U_OESchedules    Script Date: 6/5/2002 2:49:26 PM 
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_U_OESchedules]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_U_OESchedules]
GO



Create Procedure stp_U_OESchedules
	@eeClassID int,
	@EmployersID int,
	@BeginDate smalldatetime ,
	@EndDate smalldatetime,
	@EndCorrectDate smalldatetime = NULL,
	@Note1 varchar(1000) = NULL,
	@Note2 varchar(1000) = NULL,
	@Note3 varchar(1000) = NULL,
	@Note4 varchar(1000) = NULL,
	@Note5 varchar(1000) = NULL,
	@Note6 varchar(1000) = NULL,
	@Note7 varchar(1000) = NULL,
	@EmployerKey varchar(30) = Null,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@ReturnCode int Output

as


	*********COMMENT INFORMATION*******
	Creation Date 		: 4/6/2002
	Created By		: Yogesh P
	Description		: This procedure updates an existing OESchedule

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

Set @Str1 = 'Null'
Set @ReturnCode = 1

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID , @CampDBName output

	If @CampDBName != ""
		BEGIN
		
			Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.OESchedules
					Set	BeginDate = "'+ltrim(@BeginDate)+'",
						EndDate = "'+ltrim(@EndDate)+'",
						EndCorrectDate = '+isnull('"'+ltrim(@EndCorrectDate)+'"',@Str1)+',
						Note1 = '+isnull('"'+ltrim(@Note1)+'"',@Str1)+',
						Note2 = '+isnull('"'+ltrim(@Note2)+'"',@Str1)+',
						Note3 = '+isnull('"'+ltrim(@Note3)+'"',@Str1)+',
						Note4 = '+isnull('"'+ltrim(@Note4)+'"',@Str1)+',
						Note5 = '+isnull('"'+ltrim(@Note5)+'"',@Str1)+',
						Note6 = '+isnull('"'+ltrim(@Note6)+'"',@Str1)+',
						Note7 = '+isnull('"'+ltrim(@Note7)+'"',@Str1)+',
						EmployerKey = '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',				
						AuditLogonID = '+ltrim(@AuditLogonID)+'
					Where	eeClassID = '+ltrim(@eeClassID)+' and EmployersID = '+ltrim(@EmployersID)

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
		GOTO ReturnResult

	ReturnResult:
END	




GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

******/

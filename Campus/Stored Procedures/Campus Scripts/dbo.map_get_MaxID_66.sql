SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_MaxID    Script Date: 4/5/2002 10:25:42 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[map_get_MaxID_66]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[map_get_MaxID_66]
GO

CREATE PROCEDURE [dbo].[map_get_MaxID_66]
	(
		@imapEmployersID	int,
		@FieldID			int,
		@PersonsID 			int 	= 0,
		@ProductsID 		int 	= 0,
		@DependentsID 		int 	= 0,
		@PersonsCoverageID 	int 	= 0,
		@tiPrintOnly		tinyint = 0
	)

/******************************************************************
Purpose :   This stored procedure will return the current Max ID from Campus for a table

Inputs  :	@imapEmployersID	Mapper Employer ID
			@FieldID			int,

FieldID	FieldName					Table
	1	PersonsID					Persons
	2	PersonsCoverageID			Max of PersonCoverage, AppPersonCoverage and PendingPersCoverage
	3	AppPersonRecordID			AppPersonCoverage
	4	PendingPersRecordID			PendingPersCoverage
	5	PersonsCoverageID			Max of NextYearPersonCoverage and NextYearPendingPersCoverage
	6	DependentsID				Dependents
	7	DependentCoveragesID		Max of DependentCoverage and AppDependentCoverage
	8	AppDepRecordID				AppDependentCoverage
	9	DependentCoveragesID		NextYearDependentCoverage
	10	PersonCOBCoverageID			PersonCOBCoverage
	11	TableRecordID				PersonDependentCOBRACoverage
	12	RejectedID					RejectedAppDependentCoverage
	13	RejectedAppID				RejectedAppPersonCoverage
	14	RejectedID					RejectedNYPendingPersCoverage
	15	RejectedID					RejectedPendingPersCoverage

			@PersonsID 			int 	= 0,
			@ProductsID 		int 	= 0,
			@DependentsID 		int 	= 0,
			@PersonsCoverageID 	int 	= 0,
			@tiPrintOnly		tinyint = 0

Returns :   record set

Authors :	Thuy Bui	Created		06/17/2005
*******************************************************************/

AS

SET NOCOUNT ON
SET XACT_ABORT ON

DECLARE @vcSql 		varchar(500)
DECLARE @vcEmpKey	varchar(30)

DECLARE	@Range 				int,
		@EmployersID 		int,
		@AuditLogonID 		int,
		@StartID 			int,
		@EndID 				int

SELECT	@Range 				= 1,
		@EmployersID 		= 0,
		@AuditLogonID 		= -99,
		@StartID 			= 0,
		@EndID 				= 0

/*
DECLARE	@imapEmployersID	int,
		@vcTableName		varchar(50),
		@vcColumnName		varchar(50),
		@PersonsID 			int,
		@ProductsID 		int,
		@DependentsID 		int,
		@PersonsCoverageID 	int,
		@tiPrintOnly		tinyint

SELECT	@imapEmployersID	= 1,
		@vcTableName		= 'TableName',
		@vcColumnName		= 'ColumnName',
		@PersonsID 			= 0,
		@ProductsID 		= 0,
		@DependentsID 		= 0,
		@PersonsCoverageID 	= 0,
		@tiPrintOnly		= 0
*/

SET @FieldID = ISNULL(@FieldID, 0)

IF @FieldID = 0
	RAISERROR ('FieldID cannot be zero! Please contact support staff', 16, 1)
	
SET @vcEmpKey = CAST(@imapEmployersID AS varchar(30))

SELECT	@EmployersID = [EmployersID]
FROM	Employers
WHERE	EmployerKey = @vcEmpKey

SET @EmployersID = ISNULL(@EmployersID, 0)

IF @EmployersID = 0
	RAISERROR ('EmployersID cannot be zero! Please contact support staff', 16, 1)
	

EXEC dbo.stp_S_NewID	@FieldID 			= 	@FieldID,
						@Range 				= 	@Range,
						@PersonsID 			= 	@PersonsID,
						@ProductsID 		= 	@ProductsID,
						@EmployersID 		= 	@EmployersID,
						@DependentsID 		= 	@DependentsID,
						@PersonsCoverageID 	= 	@PersonsCoverageID,
						@AuditLogonID 		= 	@AuditLogonID,
						@StartID 			= 	@StartID	OUTPUT,
						@EndID 				= 	@EndID		OUTPUT


SELECT	MaxID = @EndID


RETURN


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

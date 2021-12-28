SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_MaxID    Script Date: 4/5/2002 10:25:42 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[map_get_MaxID]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[map_get_MaxID]
GO

CREATE PROCEDURE [dbo].[map_get_MaxID]
	@intMapJobID		int,
	@vcTableName		varchar(50),
	@vcColumnName		varchar(50),
	@PersonsID 			int		=	0,
	@ProductsID 		int		=	0,
	@DependentsID 		int		=	0,
	@PersonsCoverageID 	int		=	0,
	@tiFlag66			tinyint	= 	1

/******************************************************************
Purpose :   This stored procedure will return the current Max BeneficiaryPercentageID from Campus

Inputs  :	@intMapJobID	map job  id

Returns :   record set

Authors :	Hung Bui	Created		08/17/2001

			Thuy Bui	06/20/2005	6.6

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
*******************************************************************/

AS

SET NOCOUNT ON
SET XACT_ABORT ON

DECLARE @vcSql 		varchar(500)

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
DECLARE @intMapJobID		int,
		@vcTableName		varchar(50),
		@vcColumnName		varchar(50),
		@imapEmployersID	int		= 	0,
		@PersonsID 			int		=	0,
		@ProductsID 		int		=	0,
		@DependentsID 		int		=	0,
		@PersonsCoverageID 	int		=	0,
		@tiFlag66			tinyint	= 	0

SELECT 	@intMapJobID		= xxx,
		@vcTableName		= 'TableName',
		@vcColumnName		= 'ColumnName',
		@imapEmployersID	= xxx,
		@PersonsID 			= xxxxxx,
		@ProductsID 		= xxxxxx,
		@DependentsID 		= xxxxxx,
		@PersonsCoverageID 	= xxxxxx,
		@tiFlag66			= 0
*/

SET @tiFlag66 = ISNULL(@tiFlag66, 0)

IF @tiFlag66 = 1
	BEGIN
		DECLARE	@FieldID			int,
				@tiPrintOnly		tinyint

		SELECT	@FieldID			= 0,
				@tiPrintOnly		= 0
				
		
		SELECT	@FieldID =
					CASE
						WHEN @vcTableName = 'Persons' 						THEN 1
						WHEN @vcTableName = 'PersonCoverage' 				THEN 2
						WHEN @vcTableName = 'AppPersonCoverage' 			THEN 3
						WHEN @vcTableName = 'PendingPersCoverage' 			THEN 4
						WHEN @vcTableName = 'NextYearPersonCoverage' 		THEN 5
						WHEN @vcTableName = 'Dependents' 					THEN 6
						WHEN @vcTableName = 'DependentCoverage' 			THEN 7
						WHEN @vcTableName = 'AppDependentCoverage' 			THEN 8
						WHEN @vcTableName = 'NextYearDependentCoverage' 	THEN 9
						WHEN @vcTableName = 'PersonCOBCoverage' 			THEN 10
						WHEN @vcTableName = 'PersonDependentCOBRACoverage' 	THEN 11
						WHEN @vcTableName = 'RejectedAppDependentCoverage' 	THEN 12
						WHEN @vcTableName = 'RejectedAppPersonCoverage' 	THEN 13
						WHEN @vcTableName = 'RejectedNYPendingPersCoverage' THEN 14
						WHEN @vcTableName = 'RejectedPendingPersCoverage' 	THEN 15
						ELSE 0
					END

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
	END
ELSE
	BEGIN
		SET @vcSql = 
			'
			SELECT ISNULL(MAX(' + @vcColumnName + '), 0) + 1 AS MaxID
			FROM [' + @vcTableName + ']
			'

		-- PRINT @vcSql
		EXEC(@vcSql)
	END
	
	
RETURN

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


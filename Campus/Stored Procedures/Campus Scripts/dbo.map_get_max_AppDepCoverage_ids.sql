SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_max_AppDepCoverage_ids    Script Date: 4/5/2002 10:25:41 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[map_get_max_AppDepCoverage_ids]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[map_get_max_AppDepCoverage_ids]
GO

CREATE procedure [dbo].[map_get_max_AppDepCoverage_ids]
	@iEmpID 			int,
	@iJobID 			int,
	@iPersonsCoverageID	int,
	@iDependentsID		int,
	@PersonsID 			int		=	0,
	@ProductsID 		int		=	0,
	@tiFlag66			tinyint	= 	1
			     
/******************************************************************
Purpose :   This will retrieve the AppDepRecordID, DependentCoverageID, SaveOrder for the
			AppDependentCoverage table to use in Mapper

Inputs  :   EmployersId	@iEmpID 
			JobID		@iJobID 
		
Returns :   AppDepRecordID
			DependentCoverageID
			SaveOrder

Authors :	Hung Bui		Created		09/21/2001

			Thuy Bui		06/21/2005	6.6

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

set nocount on
SET XACT_ABORT ON

DECLARE @iErrNo 	int

DECLARE @vcMsg		varchar(255)

DECLARE	@intADR		int
DECLARE	@intDC		int

DECLARE @vcEmpKey	varchar(30)

/*
DECLARE @iEmpID 			int,
		@iJobID 			int,
		@iPersonsCoverageID	int,
		@iDependentsID		int,
		@PersonsID 			int,
		@ProductsID 		int,
		@tiFlag66			tinyint

SELECT	@iEmpID 			= xxx,
		@iJobID 			= xxx,
		@iPersonsCoverageID	= xxxxxx,
		@iDependentsID		= xxxxxx,
		@PersonsID 			= xxxxxx,
		@ProductsID 		= xxxxxx,
		@tiFlag66			= 	0
*/

IF @tiFlag66 = 1
	BEGIN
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
				
		
		SET @vcEmpKey = CAST(@iEmpID AS varchar(30))

		SELECT	@EmployersID = [EmployersID]
		FROM	Employers
		WHERE	EmployerKey = @vcEmpKey

		SET @EmployersID = ISNULL(@EmployersID, 0)

		IF @EmployersID = 0
			RAISERROR ('EmployersID cannot be zero! Please contact support staff', 16, 1)


		EXEC dbo.stp_S_NewID	@FieldID 			= 	7,
								@Range 				= 	@Range,
								@PersonsID 			= 	@PersonsID,
								@ProductsID 		= 	@ProductsID,
								@EmployersID 		= 	@EmployersID,
								@DependentsID 		= 	@iDependentsID,
								@PersonsCoverageID 	= 	@iPersonsCoverageID,
								@AuditLogonID 		= 	@AuditLogonID,
								@StartID 			= 	@StartID	OUTPUT,
								@EndID 				= 	@EndID		OUTPUT

		SET	@intDC = @EndID


		SET	@StartID 	= 0
		SET	@EndID 		= 0
		
		
		EXEC dbo.stp_S_NewID	@FieldID 			= 	8,
								@Range 				= 	@Range,
								@PersonsID 			= 	@PersonsID,
								@ProductsID 		= 	@ProductsID,
								@EmployersID 		= 	@EmployersID,
								@DependentsID 		= 	@iDependentsID,
								@PersonsCoverageID 	= 	@iPersonsCoverageID,
								@AuditLogonID 		= 	@AuditLogonID,
								@StartID 			= 	@StartID	OUTPUT,
								@EndID 				= 	@EndID		OUTPUT

		SET	@intADR = @EndID

		
		SELECT	@intADR
		
		SELECT	@intDC
		
		SELECT	0
		
		SELECT 	ISNULL(MAX(SaveOrder), 0) + 1
		FROM 	AppDependentCoverage
		WHERE 	PersonsCoverageID = @iPersonsCoverageID
		AND 	DependentsID = @iDependentsID
	END
ELSE
	BEGIN
		-- Get AppDepRecordID
		-- Max(AppDepRecordID) +1 From AppDependentCoverage
		SELECT 	@intADR = MAX(AppDepRecordID) 		+ 1,
				@intDC 	= MAX(DependentCoveragesID) + 1
		FROM 	AppDependentCoverage


		-- Get AppDepRecordID
		SELECT	@intADR

		-- Get DependentCoverageID
		SELECT	@intDC

		-- Max(DependentCoverageID) +1 From DependentCoverage
		SELECT 	MAX(DependentCoveragesID) + 1
		FROM 	DependentCoverage

		-- Get SaveOrder
		-- Max(SaveOrder) +1 From AppDependentCoverage Where PersonsCoverageID = x and DependentsID = x
		SELECT 	ISNULL(MAX(SaveOrder), 0) + 1
		FROM 	AppDependentCoverage
		WHERE 	PersonsCoverageID = @iPersonsCoverageID
		AND 	DependentsID = @iDependentsID
	END
	

IF @@ERROR != 0 
	BEGIN
		SET		@iErrNo = 1
		GOTO 	ERRHANDLER
	END
	
	
RETURN


ERRHANDLER:
	SELECT @vcMsg = 
		CASE @iErrNo
			WHEN 1 THEN 'Cannot get max ids for AppDependentCoverage table.'
			
			ELSE 'Unknown error occured.'
		END
		
	RAISERROR(@vcMsg, 16, 1)
	
	RETURN
	
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


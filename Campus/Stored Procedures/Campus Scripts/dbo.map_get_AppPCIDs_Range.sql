SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_max_AppPersonCovg_ids    Script Date: 02/23/2006 10:25:41 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[map_get_AppPCIDs_Range]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[map_get_AppPCIDs_Range]
GO

CREATE procedure [dbo].[map_get_AppPCIDs_Range]
	@iEmpID 		int,
	@iJobID 		int,
	@iRange			int,
	@iMapperID		int,
	@iAPC			int		OUTPUT,
	@iPC			int		OUTPUT,
	@iSaveOrder		int		OUTPUT
	
			     
/******************************************************************
Purpose :   This will retrieve 
				1) the Max(AppPersonRecordID) 	+ 1 From AppPersonCoverage
				2) the Max(PersonCoverageID) 	+ 1 From AppPersonCoverage
				3) the Max(PersonCoverageID) 	+ 1 From PersonCoverage
				4) the Max(PersonCoverageID) 	+ 1 From PendingPersonCoverage
				5) the Max(SaveOrder) 			+ 1 From AppPersonCoverage Where PersonCoverageID = x
			for the AppPersonCoverage table to use in Mapper

Inputs :   	EmployersId	@iEmpID 
			JobID		@iJobID 
		
Returns :   SaveOrder

Authors :	Hung Bui		Created		09/21/2001

			Thuy Bui		06/20/2005	6.6
			
			Thuy Bui		02/23/2006	modified to use w/ BASyncData.DLL .NET version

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

DECLARE @iErrNo		 	int
DECLARE @vcMsg			varchar(255)

DECLARE @vcEmpKey	varchar(30)

/*
DECLARE	@iEmpID 			int,
		@iJobID 			int,
		@iRange				int,
		@iMapperID			int,
		@iAPC				int		OUTPUT,
		@iPC				int		OUTPUT,
		@iSaveOrder			int		OUTPUT
		
SELECT	@iEmpID 			=	xxx,
		@iJobID 			=	xxx,
		@iRange				=	xxx,
		@iMapperID			=	xxx,
		@iAPC				=	0,
		@iPC				=	0,
		@iSaveOrder			=	0
		
*/

DECLARE	@EmployersID 		int,
		@AuditLogonID 		int,
		@StartID 			int,
		@EndID 				int

SELECT	@EmployersID 		= 0,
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


EXEC dbo.stp_S_NewID	@FieldID 			= 	3,
						@Range 				= 	@iRange,
						@PersonsID 			= 	0,
						@ProductsID 		= 	0,
						@EmployersID 		= 	@EmployersID,
						@DependentsID 		= 	0,
						@PersonsCoverageID 	= 	@iMapperID,
						@AuditLogonID 		= 	@AuditLogonID,
						@StartID 			= 	@StartID	OUTPUT,
						@EndID 				= 	@EndID		OUTPUT

SET @iAPC = @EndID


EXEC dbo.stp_S_NewID	@FieldID 			= 	2,
						@Range 				= 	@iRange,
						@PersonsID 			= 	0,
						@ProductsID 		= 	0,
						@EmployersID 		= 	@EmployersID,
						@DependentsID 		= 	0,
						@PersonsCoverageID 	= 	@iMapperID,
						@AuditLogonID 		= 	@AuditLogonID,
						@StartID 			= 	@StartID	OUTPUT,
						@EndID 				= 	@EndID		OUTPUT

SET @iPC = @EndID


-- Max(SaveOrder) + 1 From AppPersonCoverage Where PersonCoverageID = x
SELECT  @iSaveOrder = ISNULL(Max(SaveOrder), 0) + 1
FROM 	AppPersonCoverage
WHERE 	PersonsCoverageID = @iMapperID
	
	
IF @@ERROR != 0 
	BEGIN
		SET		@iErrNo = 1
		GOTO 	ERRHANDLER
	END
	
	
RETURN


ERRHANDLER:
	SELECT @vcMsg = 
		CASE @iErrNo
			WHEN 1 THEN 'Cannot get max ids for AppPersonCoverage table.'
			
			ELSE 'Unknown error occured.'
		END
		
	RAISERROR(@vcMsg, 16, 1)
	
	RETURN
	
	
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


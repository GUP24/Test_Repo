Create Procedure stage.sp_UpdateMapperUsage (
	@Username Varchar (255),
	@mapJobId int,
	@Form Varchar (255))

As Begin

	/*************************************************************************
	Purpose :	Updates MapperBe Usage table
	Created :	12-Nov-2019
	History :	
	*************************************************************************/
	Insert Into mapMapperUsage (
		Username,
		mapJobId,
		Form,
		AccessTime)
	Select
		@UserName,
		@mapJobId,
		@Form,
		GetDate()

End
Go

Exec dba.StageToDbo
Go